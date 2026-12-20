# ==============================================================================
# database.py
# Mengelola koneksi ke database MySQL (Connection Pool), pembacaan file .env,
# serta penanganan error otomatis dari Stored Procedure (SQLSTATE '45000').
# ==============================================================================

import os
from pathlib import Path
from contextlib import contextmanager
from fastapi import HTTPException
import mysql.connector
from mysql.connector import pooling

# Membaca file .env secara mandiri (tanpa library python-dotenv) lalu menyimpannya ke os.environ.
# Akan mengecek backend/.env terlebih dahulu, jika tidak ada akan mengambil .env di folder root.
def load_env_file():
    base_dir = Path(__file__).resolve().parent
    for env_path in (base_dir / ".env", base_dir.parent / ".env"):
        if env_path.exists():
            with open(env_path, "r", encoding="utf-8") as f:
                for line in f:
                    line = line.strip()
                    if line and not line.startswith("#") and "=" in line:
                        key, val = line.split("=", 1)
                        key = key.strip()
                        val = val.strip().strip("'\"")
                        os.environ[key] = val
            break

# Muat konfigurasi .env saat file ini pertama kali di-import
load_env_file()

# Variabel global untuk menyimpan Connection Pool (dibuat hanya sekali / lazy initialization)
_pool = None

# Membuat atau mengembalikan Connection Pool MySQL (maksimal 10 koneksi siap pakai)
def get_pool():
    global _pool
    if _pool is None:
        load_env_file()
        db_user = os.getenv("DB_USER")
        db_name = os.getenv("DB_NAME")
        if not db_user or not db_name:
            raise HTTPException(
                status_code=500,
                detail="DB_USER dan DB_NAME wajib diatur di file .env!",
            )
        db_config = {
            "host": os.getenv("DB_HOST", "localhost"),
            "user": db_user,
            "password": os.getenv("DB_PASSWORD", ""),
            "database": db_name,
            "port": int(os.getenv("DB_PORT", "3306")),
            "pool_name": "ratingfilm_pool",
            "pool_size": 10,
            "autocommit": True
        }
        try:
            _pool = pooling.MySQLConnectionPool(**db_config)
        except mysql.connector.Error as err:
            raise HTTPException(
                status_code=500,
                detail=f"Koneksi database gagal diinisialisasi: {err.msg}"
            )
    return _pool

# Context manager untuk dipakai dengan blok 'with get_db_cursor() as cursor:'.
# Otomatis membuka koneksi, mengembalikan hasil dalam bentuk dict/JSON, menangkap error MySQL,
# dan selalu menutup cursor & mengembalikan koneksi ke pool setelah selesai.
@contextmanager
def get_db_cursor():
    pool = get_pool()
    conn = None
    cursor = None
    try:
        conn = pool.get_connection()
        cursor = conn.cursor(dictionary=True)
        yield cursor
    except mysql.connector.Error as err:
        # SQLSTATE '45000' berasal dari SIGNAL validasi pada Stored Procedure (ubah jadi HTTP 400)
        if getattr(err, "sqlstate", None) == "45000":
            raise HTTPException(status_code=400, detail=err.msg)
        # Error 1062 menandakan data duplikat pada kolom UNIQUE/PRIMARY KEY (ubah jadi HTTP 409)
        if getattr(err, "errno", None) == 1062:
            raise HTTPException(status_code=409, detail=f"Data duplikat terdeteksi: {err.msg}")
        # Error MySQL lainnya (misalnya akses ditolak / syntax error) diubah jadi HTTP 500
        raise HTTPException(status_code=500, detail=f"Database error: {err.msg}")
    finally:
        if cursor:
            cursor.close()
        if conn:
            conn.close()
