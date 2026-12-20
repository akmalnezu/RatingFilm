# Dokumentasi Kode — Sistem Rating & Review Film (MBD)

Dokumen ini menjelaskan fungsi **setiap file dan bagian kode** di proyek ini agar Anda memahami bagaimana alur kerja backend FastAPI dan koneksinya ke database MySQL `ratingfilm`.

---

## 1. Alur Kerja Aplikasi

```text
Browser / Swagger UI (http://localhost:8000/docs)
        │
        ▼
backend/main.py          ← Pintu masuk utama, mendaftarkan semua router & CORS
        │
        ▼
backend/routers/*.py     ← Menentukan alamat URL (endpoint) & memanggil SQL
        │  └── backend/schemas.py   ← Memvalidasi isi JSON dari user (Pydantic)
        ▼
backend/database.py      ← Membaca .env, mengambil koneksi dari pool, & tangkap error MySQL
        │
        ▼
MySQL (ratingfilm)       ← Menjalankan Stored Procedure / View / Trigger / Function
```

---

## 2. Penjelasan Kode di Folder `backend/`

### A. `backend/main.py` (Entry Point Server)
File utama yang pertama kali dijalankan oleh `uvicorn`.

| Bagian Kode | Fungsi |
| :--- | :--- |
| `app = FastAPI(...)` | Membuat instance aplikasi FastAPI, mengatur judul, deskripsi, dan mengaktifkan Swagger UI (`/docs`) serta ReDoc (`/redoc`). |
| `app.add_middleware(CORSMiddleware, ...)` | Mengizinkan API diakses dari frontend/domain lain (*Cross-Origin Resource Sharing*). |
| `app.include_router(...)` | Mendaftarkan semua file router (`auth`, `films`, `reviews`, `watchlist`, `users`) agar endpoint-nya aktif. |
| `GET /` (`root()`) | Menampilkan ringkasan nama API dan daftar endpoint yang tersedia. |
| `GET /health` (`health_check()`) | Mengetes apakah server bisa terhubung ke MySQL dengan menjalankan `SELECT 1 + 1`. |
| `if __name__ == "__main__":` | Memungkinkan file dijalankan langsung via `python main.py` dengan port dari `.env` (default `8000`). |

---

### B. `backend/database.py` (Koneksi & Penanganan Error MySQL)
File ini mengatur semua urusan koneksi ke database MySQL.

| Bagian Kode | Fungsi |
| :--- | :--- |
| `load_env_file()` | Membaca file `.env` (cek di `backend/.env` dulu, kalau tidak ada otomatis cek `.env` di root) lalu memasukkan nilainya ke `os.environ` tanpa perlu library tambahan. |
| `get_pool()` | Membuat **Connection Pool** (`MySQLConnectionPool` ukuran 10 koneksi) secara *lazy* (baru dibuat saat pertama kali dibutuhkan). Connection Pool membuat koneksi lebih cepat karena koneksi dipakai ulang, bukan buka-tutup terus. |
| `get_db_cursor()` | **Context manager** (`with get_db_cursor() as cursor:`) yang:<br>1. Mengambil koneksi dari pool & membuat cursor dengan format `dictionary=True` (hasil query langsung berupa dict/JSON, bukan tuple).<br>2. **Menangkap `SQLSTATE '45000'`** (error buatan dari `SIGNAL` di Stored Procedure, misal email duplikat) dan mengubahnya menjadi HTTP `400 Bad Request`.<br>3. Menangkap error duplikat (`errno == 1062`) menjadi HTTP `409 Conflict`.<br>4. Selalu menutup `cursor` dan mengembalikan `conn` ke pool di blok `finally`. |

---

### C. `backend/schemas.py` (Validasi Input Request)
Menggunakan **Pydantic (`BaseModel`)** untuk memastikan data JSON yang dikirim user sudah benar sebelum masuk ke database. Jika ada field yang kurang atau tipe datanya salah, FastAPI otomatis menolak dengan HTTP `422 Unprocessable Entity`.

| Class | Dipakai di Endpoint | Validasi yang Diterapkan |
| :--- | :--- | :--- |
| `UserRegisterRequest` | `POST /api/auth/register` | `username` (2–50 karakter), `email` (maks 100), `password` (4–100). |
| `UserLoginRequest` | `POST /api/auth/login` | `akun` (username atau email) dan `password`. |
| `AdminLoginRequest` | `POST /api/auth/admin/login` | `username` dan `password` admin. |
| `FilmCreateRequest` | `POST /api/films` | `admin_id`, `judul`, `sutradara`, `pemeran`, `tahun_rilis`, `sinopsis`, dan `genres` (opsional). |
| `FilmUpdateRequest` | `PUT /api/films/{film_id}` | `judul`, `sutradara`, `pemeran`, `tahun_rilis`, `sinopsis`. |
| `FilmGenreRequest` | `POST /api/films/{film_id}/genres` | `nama_genre` (maks 50 karakter). |
| `ReviewCreateRequest` | `POST /api/reviews` | `user_id`, `film_id`, `nilai` (`ge=1, le=10` → wajib angka 1 sampai 10), `isi_review` (maks 250 karakter). |
| `WatchlistRequest` | `POST /api/watchlist` | `user_id` dan `film_id`. |

---

### D. `backend/routers/auth.py` (Autentikasi)
Prefix URL: `/api/auth`

| Fungsi | Method & URL | Yang Dilakukan |
| :--- | :--- | :--- |
| `register_user()` | `POST /api/auth/register` | Memanggil `CALL RegistrasiUser(username, email, password)`. Mengembalikan status `201 Created`. |
| `login_user()` | `POST /api/auth/login` | Memanggil `CALL LoginUser(akun, password)`. Karena procedure melakukan `SELECT * FROM user`, hasil barisnya dibaca lewat `cursor.stored_results()`. |
| `login_admin()` | `POST /api/auth/admin/login` | Memanggil `CALL LoginAdmin(username, password)` dan membaca data admin dari `cursor.stored_results()`. |

---

### E. `backend/routers/films.py` (Film & Genre)
Prefix URL: `/api/films`

| Fungsi | Method & URL | Sumber DB | Yang Dilakukan |
| :--- | :--- | :--- | :--- |
| `get_films()` | `GET /api/films` atau `?genre=...` | Procedure / View | Jika query `?genre=` diisi → `CALL FilterFilmByGenre(genre)`. Jika kosong → `SELECT * FROM FilmLengkapDenganGenre`. |
| `get_popular_films()` | `GET /api/films/popular` | View | Mengambil 10 film teratas dari `ViewFilmPopuler`. |
| `get_films_with_average_rating()` | `GET /api/films/summary-ratings` | View | Mengambil daftar film & rata-rata rating dari `FilmWithAverageRating`. |
| `get_film_detail()` | `GET /api/films/{film_id}` | View | Mengambil detail 1 film dari `FilmLengkapDenganGenre` + daftar ulasannya dari `ViewDetailReview`. Jika tidak ada, melempar HTTP `404`. |
| `create_film()` | `POST /api/films` | Procedure | Memanggil `CALL TambahFilm(...)` (HTTP `201 Created`). |
| `update_film()` | `PUT /api/films/{film_id}` | Procedure | Memanggil `CALL UbahFilm(...)`. |
| `delete_film()` | `DELETE /api/films/{film_id}` | Procedure | Memanggil `CALL HapusFilm(film_id)`. |
| `add_genre_to_film()` | `POST /api/films/{film_id}/genres` | Procedure | Memanggil `CALL TambahGenreKeFilm(film_id, nama_genre)`. |

---

### F. `backend/routers/reviews.py` (Rating & Ulasan)
Prefix URL: `/api/reviews`

| Fungsi | Method & URL | Sumber DB | Yang Dilakukan |
| :--- | :--- | :--- | :--- |
| `get_reviews()` | `GET /api/reviews` | View | Membaca `ViewDetailReview` dengan filter opsional `?film_id=` dan/atau `?user_id=`. |
| `submit_review()` | `POST /api/reviews` | Procedure | Memanggil `CALL BeriUlasan(user_id, film_id, nilai, isi_review)`. Otomatis insert/update rating & review (sekaligus memicu trigger update rating film & hapus watchlist). |
| `delete_review()` | `DELETE /api/reviews` | Procedure | Memanggil `CALL HapusUlasan(user_id, film_id)` berdasarkan query param `?user_id=&film_id=`. |

---

### G. `backend/routers/watchlist.py` (Daftar Tontonan)
Prefix URL: `/api/watchlist`

| Fungsi | Method & URL | Sumber DB | Yang Dilakukan |
| :--- | :--- | :--- | :--- |
| `get_user_watchlist()` | `GET /api/watchlist/{user_id}` | View | Mengambil daftar film di watchlist milik user dari `DaftarWatchlistUser`. |
| `add_to_watchlist()` | `POST /api/watchlist` | Procedure | Memanggil `CALL TambahWatchlist(user_id, film_id)`. |
| `remove_from_watchlist()` | `DELETE /api/watchlist` | Procedure | Memanggil `CALL HapusWatchlist(user_id, film_id)` berdasarkan query param `?user_id=&film_id=`. |

---

### H. `backend/routers/users.py` (User & Admin)
Prefix URL: `/api/users`

| Fungsi | Method & URL | Sumber DB | Yang Dilakukan |
| :--- | :--- | :--- | :--- |
| `get_all_users_activity()` | `GET /api/users/activity` | View | Mengambil ringkasan aktivitas semua user dari `AktivitasUser`. |
| `get_user_activity()` | `GET /api/users/{user_id}/activity` | View | Mengambil ringkasan aktivitas 1 user dari `AktivitasUser` (HTTP `404` jika tidak ditemukan). |
| `delete_user_account()` | `DELETE /api/users/{user_id}` | Procedure | Memanggil `CALL HapusAkun(user_id)`. |
| `delete_admin_account()` | `DELETE /api/users/admin/{admin_id}` | Procedure | Memanggil `CALL HapusAKunAdmin(admin_id)`. |

---

## 3. Penjelasan File Pendukung di Root

| File | Fungsi |
| :--- | :--- |
| `.env` | Menyimpan konfigurasi aktif (`PORT=8000`, `DB_USER=user_film`, `DB_PASSWORD=password123`, `DB_NAME=ratingfilm`, `DB_PORT=3306`). |
| `run.bat` | Script Windows yang otomatis berpindah ke folder `backend/` (`cd /d "%~dp0backend"`) lalu menjalankan `uvicorn main:app --reload --port 8000`. |
| `test_grant.py` | Script Python terpisah untuk membuktikan hak akses `user_film`: mengecek `SHOW GRANTS`, menguji `CALL FilterFilmByGenre` (harus berhasil), serta menguji `SELECT` langsung dan `DROP TABLE` (harus ditolak). |
| `endpoint.txt` | Daftar ringkas URL, Method, dan contoh JSON body dari seluruh endpoint. |
| `database/00_Schema.sql` s/d `06_Grant.sql` | File SQL pembentuk database: Tabel (`00`), Function (`01`), Procedure (`02`), Trigger (`03`), View (`04`), Index (`05`), dan Hak Akses/Grant (`06`). |

---

## 4. Catatan Penting Hak Akses (`user_film`)
Saat ini `user_film` di MySQL hanya memiliki hak **`EXECUTE`** (tanpa `SELECT`):
* Semua endpoint yang bertanda **Procedure** (`CALL ...`) **berjalan lancar**.
* Semua endpoint yang bertanda **View** (`SELECT * FROM ...`) akan ditolak oleh MySQL (`SELECT command denied`) selama `user_film` tidak diberi hak `SELECT` (atau selama query View tersebut belum dibungkus ke dalam Stored Procedure).
