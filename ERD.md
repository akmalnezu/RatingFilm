# Entity Relationship Diagram (ERD) — Database `ratingfilm`

Dokumen ini berisi desain **ERD** untuk sistem **Rating dan Review Film** (`database/00_Schema.sql`), lengkap dengan entitas, atribut, Primary Key (`PK`), Foreign Key (`FK`), dan kardinalitas relasi.

---

## 1. Diagram ERD

```mermaid
erDiagram
    ADMIN {
        int id PK
        varchar username
        varchar password
        datetime create_at
    }

    USER {
        int id PK
        varchar username
        varchar email
        varchar password
        datetime create_at
        datetime update_at
    }

    FILM {
        int id PK
        int admin_id FK
        varchar judul
        varchar sutradara
        varchar pemeran
        int tahun_rilis
        varchar sinopsis
        decimal rating
        datetime create_at
        datetime update_at
    }

    GENRE {
        int id PK
        varchar nama_genre UK
    }

    FILM_GENRE {
        int film_id PK, FK
        int genre_id PK, FK
    }

    RATING {
        int id PK
        int user_id FK
        int film_id FK
        int nilai
        datetime create_at
        datetime update_at
    }

    REVIEW {
        int id PK
        int user_id FK
        int film_id FK
        varchar isi_review
        datetime create_at
        datetime update_at
    }

    WATCHLIST {
        int id PK
        int user_id FK
        int film_id FK
        datetime create_at
    }

    ADMIN ||--o{ FILM : "mengelola"
    FILM ||--o{ FILM_GENRE : "memiliki"
    GENRE ||--o{ FILM_GENRE : "dikategorikan_pada"
    USER ||--o{ RATING : "memberikan"
    FILM ||--o{ RATING : "menerima"
    USER ||--o{ REVIEW : "menulis"
    FILM ||--o{ REVIEW : "memiliki"
    USER ||--o{ WATCHLIST : "menyimpan"
    FILM ||--o{ WATCHLIST : "masuk_ke"
```

---

## 2. Ringkasan Relasi & Kardinalitas

| Relasi | Kardinalitas | Penjelasan |
| :--- | :---: | :--- |
| `admin` $\rightarrow$ `film` | **1 : N** | Satu admin dapat menambahkan dan mengelola banyak film. |
| `film` $\leftrightarrow$ `genre` *(via `film_genre`)* | **M : N** | Satu film dapat memiliki banyak genre, dan satu genre dapat dimiliki banyak film. Dipecah menggunakan tabel junction `film_genre` (`ON DELETE CASCADE`). |
| `user` $\rightarrow$ `rating` $\leftarrow$ `film` | **1 : N** | Satu user dapat memberi rating (1–10) pada banyak film; satu film dapat menerima rating dari banyak user. |
| `user` $\rightarrow$ `review` $\leftarrow$ `film` | **1 : N** | Satu user dapat menulis ulasan pada banyak film; satu film dapat memiliki banyak ulasan. |
| `user` $\rightarrow$ `watchlist` $\leftarrow$ `film` | **1 : N** | Satu user dapat menyimpan banyak film di watchlist; satu film dapat masuk ke watchlist banyak user. |

---

## 3. Alur Penghapusan Parent $\rightarrow$ Child (1 Trigger = 1 Child)

* **Saat `film` dihapus (`CALL HapusFilm`):**
  1. `BeforeDeleteFilm_HapusRating` $\rightarrow$ menghapus child di tabel `rating`
  2. `BeforeDeleteFilm_HapusReview` $\rightarrow$ menghapus child di tabel `review`
  3. `BeforeDeleteFilm_HapusWatchlist` $\rightarrow$ menghapus child di tabel `watchlist`
  4. `ON DELETE CASCADE` pada `film_genre` $\rightarrow$ menghapus relasi genre film secara otomatis.

* **Saat `user` dihapus (`CALL HapusAkun`):**
  1. `BeforeDeleteUser_HapusRating` $\rightarrow$ menghapus child di tabel `rating`
  2. `BeforeDeleteUser_HapusReview` $\rightarrow$ menghapus child di tabel `review`
  3. `BeforeDeleteUser_HapusWatchlist` $\rightarrow$ menghapus child di tabel `watchlist`

---

## 4. Alur ID & Role pada API

1. **User Login** (`POST /api/auth/login`) $\rightarrow$ `CALL LoginUser` $\rightarrow$ menghasilkan JWT Token berisi `sub = user_id` dan `role = "user"`.
   * Token dipakai di header `Authorization: Bearer <token>` untuk endpoint User (`/api/reviews`, `/api/watchlist/me`, `/api/users/me/activity`, `/api/users/me`). `user_id` diambil otomatis dari token.
   * Jika token `user` dipakai ke endpoint Admin (`POST/PUT/DELETE /api/films`, `GET /api/users/activity`, `DELETE /api/users/admin/{id}`) $\rightarrow$ **ditolak `403 Forbidden`**.
2. **Admin Login** (`POST /api/auth/admin/login`) $\rightarrow$ `CALL LoginAdmin` $\rightarrow$ menghasilkan JWT Token berisi `sub = admin_id` dan `role = "admin"`.
   * Token dipakai untuk endpoint Admin (`POST /api/films`, `PUT /api/films/{id}`, `DELETE /api/films/{id}`, `POST /api/films/{id}/genres`, `GET /api/users/activity`, `DELETE /api/users/admin/{id}`). `admin_id` diambil otomatis dari token.
