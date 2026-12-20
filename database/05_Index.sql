-- =============================================================================
-- 05_Index.sql
-- Membuat Index pada kolom-kolom yang sering dipakai di WHERE, JOIN, dan ORDER BY
-- untuk mempercepat performa pencarian dan pembacaan data.
-- Catatan: Kolom dengan constraint UNIQUE (seperti genre.nama_genre) otomatis
-- memiliki index bawaan di MySQL sehingga tidak perlu dibuat ulang.
-- =============================================================================

-- Index pada tabel user & admin untuk mempercepat login & cek duplikat
create index idx_user_username on user(username);
create index idx_user_email on user(email);
create index idx_admin_username on admin(username);

-- Index pada tabel film untuk mempercepat pencarian, filter, dan pengurutan rating
create index idx_film_judul on film(judul);
create index idx_film_sutradara on film(sutradara);
create index idx_film_tahun_rilis on film(tahun_rilis);
create index idx_film_rating on film(rating);
create index idx_film_deleted_at on film(deleted_at);

-- Index pada tabel rating untuk mempercepat pengecekan rating per user & perhitungan rata-rata film
create index idx_rating_user_film on rating(user_id, film_id);
create index idx_rating_film on rating(film_id);

-- Index pada tabel review untuk mempercepat pencarian ulasan per user dan per film
create index idx_review_user_film on review(user_id, film_id);
create index idx_review_film on review(film_id);

-- Index pada tabel watchlist untuk mempercepat cek duplikat & daftar tontonan per user
create index idx_watchlist_user_film on watchlist(user_id, film_id);
