# Sistem Rating & Review Film — Manajemen Basis Data (MBD)

REST API berbasis **Python (FastAPI)** dan **MySQL/MariaDB** untuk sistem katalog, rating, ulasan, dan watchlist film. Seluruh operasi database di API 100% menggunakan **`CALL` Stored Procedure** (tanpa `SELECT` langsung di kode API), dilengkapi **JWT Role-Based Access Control (User vs Admin)**, **Soft Delete + Restore**, serta pembatasan hak akses database **`EXECUTE` saja**.

---

## Fitur Utama

* **100% `CALL` Stored Procedure di API:** Tidak ada query `SELECT` tabel/view langsung di kode backend, dan tidak ada `SELECT *` di dalam Stored Procedure.
* **Role-Based Access Control (JWT `HS256`):**
  * `user_id` dan `admin_id` otomatis diambil dari JWT Token hasil endpoint Login (tidak diketik manual di body).
  * User biasa otomatis ditolak (`403 Forbidden`) jika mengakses endpoint Admin, dan sebaliknya.
* **Hak Akses Database Terbatas (`06_Grant.sql`):** Backend terhubung memakai akun `user_film` yang hanya memiliki `GRANT EXECUTE ON ratingfilm.*` (bukan `root`).
* **Soft Delete, Restore, & Hard Delete:** Penghapusan film oleh Admin bersifat *Soft Delete* (`deleted_at`), dapat dilihat di daftar terhapus (`/api/films/deleted`), dipulihkan (`/restore`), atau dihapus permanen (`/permanent`).
* **Trigger Otomatis (1 Trigger = 1 Child):** Perhitungan rata-rata rating otomatis, penghapusan watchlist setelah memberi rating, serta 1 Trigger per 1 tabel child saat penghapusan parent `film` dan `user`.

---

## Struktur Proyek

```text
MBD/
├── backend/
│   ├── main.py              # Entry point FastAPI & seluruh daftar endpoint (tanpa def)
│   ├── security.py          # Pembuatan & verifikasi JWT + Role Guard (require_admin / require_user)
│   ├── database.py          # Connection Pool MySQL, pembacaan .env, & handler SQLSTATE '45000'
│   ├── schemas.py           # Validasi input JSON (Pydantic)
│   ├── requirements.txt     # Dependensi Python
│   └── handlers/
│       ├── __init__.py      # Re-export seluruh fungsi handler
│       ├── response.py      # Helper format respons JSON & logging error
│       ├── general.py       # Root (/) & Health Check (/health)
│       ├── auth.py          # Registrasi & Login (User & Admin)
│       ├── films.py         # Katalog, Cari Film, Filter Genre, CRUD Admin, Soft Delete & Restore
│       ├── reviews.py       # Lihat, Beri/Update, & Hapus Ulasan/Rating
│       ├── watchlist.py     # Daftar Tontonan User
│       └── users.py         # Aktivitas User & Hapus Akun
├── database/
│   ├── 00_Schema.sql        # 8 Tabel relasional (PK, FK, NOT NULL, UNIQUE, CHECK, deleted_at)
│   ├── 01_Function.sql      # 14 Stored Functions
│   ├── 02_Procedure.sql     # 27 Stored Procedures (Write & Read, ACID, tanpa SELECT *)
│   ├── 03_Trigger.sql       # 9 Triggers (sinkronisasi rating & 1 trigger = 1 child)
│   ├── 04_View.sql          # 9 Views (termasuk ViewUserProfil, ViewAdminProfil, ViewFilmTerhapus)
│   ├── 05_Index.sql         # 13 Indexes
│   └── 06_Grant.sql         # DCL: user_film dengan GRANT EXECUTE saja
├── .env.example             # Template konfigurasi environment
├── .gitignore
├── ERD.md                   # Diagram Entity Relationship & kardinalitas
├── DOKUMENTASI.md           # Dokumentasi arsitektur proyek
├── run.bat                  # Script cepat menjalankan server FastAPI di Windows
└── test_grant.py            # Script pembuktian hak akses EXECUTE-only pada user_film
```

---

## Cara Instalasi & Menjalankan

### 1. Setup Database MySQL
1. Nyalakan MySQL (XAMPP / Laragon) lalu buat database baru bernama **`ratingfilm`**.
2. Jalankan file SQL di folder `database/` secara berurutan melalui phpMyAdmin (sebagai `root`):
   1. `database/00_Schema.sql`
   2. `database/01_Function.sql`
   3. `database/04_View.sql`
   4. `database/02_Procedure.sql`
   5. `database/03_Trigger.sql`
   6. `database/05_Index.sql`
   7. `database/06_Grant.sql` *(membuat akun `user_film` dengan hak akses `EXECUTE` saja)*

### 2. Konfigurasi `.env`
Salin `.env.example` menjadi `.env`, lalu sesuaikan nilainya (pastikan `JWT_SECRET` minimal 32 karakter):
```env
PORT=8000
DB_HOST=localhost
DB_USER=user_film
DB_PASSWORD=password123
DB_NAME=ratingfilm
DB_PORT=3306
JWT_SECRET=ganti-dengan-kunci-rahasia-acak-minimal-32-karakter
JWT_EXPIRE_SECONDS=86400
```

### 3. Install Dependensi & Jalankan Server
```powershell
pip install -r backend/requirements.txt
```
Jalankan server dengan klik dua kali **`run.bat`**, atau lewat terminal:
```powershell
cd backend
uvicorn main:app --reload --port 8000
```

Buka **Swagger UI** di browser: **`http://localhost:8000/docs`**

---

## Daftar Endpoint

### Public (Tanpa Login)
| Method | Endpoint | Stored Procedure |
| :--- | :--- | :--- |
| `GET` | `/` | — |
| `GET` | `/health` | `CALL HealthCheck()` |
| `POST` | `/api/auth/register` | `CALL RegistrasiUser(...)` |
| `POST` | `/api/auth/login` | `CALL LoginUser(...)` $\rightarrow$ JWT `role: "user"` |
| `POST` | `/api/auth/admin/login` | `CALL LoginAdmin(...)` $\rightarrow$ JWT `role: "admin"` |
| `GET` | `/api/films` (`?q=` / `?genre=`) | `CALL GetAllFilms()` / `CariFilm()` / `FilterFilmByGenre()` |
| `GET` | `/api/films/popular` | `CALL GetPopularFilms()` |
| `GET` | `/api/films/summary-ratings` | `CALL GetFilmSummaryRatings()` |
| `GET` | `/api/films/{film_id}` | `CALL GetFilmDetail(...)` |
| `GET` | `/api/reviews` | `CALL GetReviews(...)` |

### Khusus User (`role: "user"` — ID Otomatis dari Token)
| Method | Endpoint | Stored Procedure |
| :--- | :--- | :--- |
| `POST` | `/api/reviews` | `CALL BeriUlasan(...)` |
| `DELETE` | `/api/reviews?film_id=...` | `CALL HapusUlasan(...)` |
| `GET` | `/api/watchlist/me` | `CALL GetUserWatchlist(...)` |
| `POST` | `/api/watchlist` | `CALL TambahWatchlist(...)` |
| `DELETE` | `/api/watchlist?film_id=...` | `CALL HapusWatchlist(...)` |
| `GET` | `/api/users/me/activity` | `CALL GetUserActivity(...)` |
| `DELETE` | `/api/users/me` | `CALL HapusAkun(...)` |

### Khusus Admin (`role: "admin"` — User Biasa Ditolak `403`)
| Method | Endpoint | Stored Procedure |
| :--- | :--- | :--- |
| `POST` | `/api/films` | `CALL TambahFilm(...)` |
| `PUT` | `/api/films/{film_id}` | `CALL UbahFilm(...)` |
| `DELETE` | `/api/films/{film_id}` | `CALL HapusFilm(...)` *(Soft Delete)* |
| `GET` | `/api/films/deleted` | `CALL GetDeletedFilms()` *(Trash)* |
| `PUT` | `/api/films/{film_id}/restore` | `CALL RestoreFilm(...)` |
| `DELETE` | `/api/films/{film_id}/permanent` | `CALL HapusFilmPermanen(...)` *(Hard Delete + 3 Trigger)* |
| `POST` | `/api/films/{film_id}/genres` | `CALL TambahGenreKeFilm(...)` |
| `GET` | `/api/users/activity` | `CALL GetAllUsersActivity()` |
| `DELETE` | `/api/users/admin/{admin_id}` | `CALL HapusAKunAdmin(...)` |

---

## Uji Pembuktian Hak Akses Database
Jalankan perintah berikut untuk membuktikan `user_film` hanya bisa melakukan `EXECUTE` dan ditolak saat mencoba `SELECT` langsung atau `DROP TABLE`:
```powershell
python test_grant.py
```
