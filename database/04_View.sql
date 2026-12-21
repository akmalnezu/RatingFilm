-- Active: 1797797931172@@127.0.0.1@3306@ratingfilm
-- =============================================================================
-- 04_View.sql
-- Berisi seluruh View (tabel virtual) untuk mempermudah pembacaan data oleh
-- Stored Procedure. Seluruh View film publik otomatis menyembunyikan film yang
-- sudah di-soft delete (deleted_at IS NULL).
-- =============================================================================

-- View 1: Menampilkan daftar film aktif beserta rating rata-ratanya
drop view if exists FilmWithAverageRating;
create view FilmWithAverageRating as
select f.id, f.judul, f.sutradara, f.pemeran, f.tahun_rilis, f.sinopsis, f.rating as average_rating
from film f
where f.deleted_at is null;

-- View 2: Menampilkan detail ulasan/review lengkap untuk film yang masih aktif
drop view if exists ViewDetailReview;
create view ViewDetailReview as
select 
    f.id as film_id,
    f.judul as judul_film,
    u.id as user_id, 
    u.username as nama_user, 
    r.nilai as rating_diberikan,
    rv.isi_review as isi_review,
    rv.create_at as tanggal_review
from review rv
join user u on rv.user_id = u.id
join film f on rv.film_id = f.id
left join rating r on rv.user_id = r.user_id and rv.film_id = r.film_id
where f.deleted_at is null;

-- View 3: Menampilkan ringkasan aktivitas tiap user (memakai Function TotalWatchlist)
drop view if exists AktivitasUser;
create view AktivitasUser as
select
    u.id as user_id,
    u.username as nama_user,
    u.email as email_user,
    (select count(*) from rating where user_id = u.id) as total_rating_diberikan,
    (select count(*) from review where user_id = u.id) as total_review_ditulis,
    TotalWatchlist(u.id) as total_film_di_watchlist
from user u;

-- View 4: Menampilkan daftar film aktif yang ada di watchlist user
drop view if exists DaftarWatchlistUser;
create view DaftarWatchlistUser as
select
    u.id as user_id,
    u.username as nama_user,
    f.id as film_id,
    f.judul as judul_film,
    w.create_at as tanggal_ditambahkan
from watchlist w
join user u on w.user_id = u.id
join film f on w.film_id = f.id
where f.deleted_at is null;

-- View 5: Menampilkan statistik popularitas film aktif (memakai Function AverageRating)
drop view if exists ViewFilmPopuler;
create view ViewFilmPopuler as
select 
    f.id as film_id,
    f.judul as judul_film,
    f.tahun_rilis,
    AverageRating(f.id) as rating_rata_rata,
    (select count(*) from rating where film_id = f.id) as jumlah_pemberi_rating,
    (select count(*) from review where film_id = f.id) as jumlah_review
from film f
where f.deleted_at is null;

-- View 6: Menampilkan detail film aktif lengkap beserta daftar genre (GROUP_CONCAT)
drop view if exists FilmLengkapDenganGenre;
create view FilmLengkapDenganGenre as
select
    f.id as film_id,
    f.judul,
    group_concat(g.nama_genre SEPARATOR ', ') as genre,
    f.sutradara,
    f.pemeran,
    f.tahun_rilis,
    f.sinopsis,
    f.rating as average_rating
from film f
left join film_genre fg on f.id = fg.film_id
left join genre g on fg.genre_id = g.id
where f.deleted_at is null
group by f.id, f.judul, f.sutradara, f.pemeran, f.tahun_rilis, f.sinopsis, f.rating;

-- View 7: Profil publik user tanpa kolom password (dipakai oleh Procedure LoginUser)
drop view if exists ViewUserProfil;
create view ViewUserProfil as
select id, username, email, create_at, update_at
from user;

-- View 8: Profil publik admin tanpa kolom password (dipakai oleh Procedure LoginAdmin)
drop view if exists ViewAdminProfil;
create view ViewAdminProfil as
select id, username, create_at
from admin;

-- View 9: Daftar film yang sudah di-soft delete (khusus Admin untuk melihat sampah / restore)
drop view if exists ViewFilmTerhapus;
create view ViewFilmTerhapus as
select
    f.id as film_id,
    f.judul,
    f.sutradara,
    f.pemeran,
    f.tahun_rilis,
    f.sinopsis,
    f.rating as average_rating,
    f.deleted_at
from film f
where f.deleted_at is not null;