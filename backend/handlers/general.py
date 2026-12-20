# ==============================================================================
# handlers/general.py
# Berisi handler untuk endpoint umum: ringkasan API (/) dan cek kesehatan DB (/health).
# 100% menggunakan CALL Stored Procedure (tanpa SELECT langsung di API).
# ==============================================================================

from database import get_db_cursor
from handlers.response import log_error

# Handler endpoint root (/) untuk menampilkan informasi dasar API
def root():
    return {
        "name": "MBD Film Database API (FastAPI)",
        "version": "1.0.0",
        "description": "API Rating & Review Film — 100% CALL Stored Procedure & JWT RBAC.",
        "docs": "/docs",
        "redoc": "/redoc",
    }

# Handler endpoint /health untuk mengecek koneksi ke database MySQL via CALL HealthCheck()
def health_check():
    try:
        with get_db_cursor() as cursor:
            cursor.callproc("HealthCheck")
            row = None
            for result in cursor.stored_results():
                rows = result.fetchall()
                if rows:
                    row = rows[0]
                    break
            return {"status": "ok", "db": "connected", "source": "Procedure HealthCheck", "result": row["health"] if row else None}
    except Exception as e:
        log_error("health_check", e)
        return {"status": "error", "db": "disconnected", "error": str(e)}
