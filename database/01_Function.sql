-- =============================================================================
-- 01_Function.sql
-- Berisi seluruh Stored Function MySQL (perhitungan & pengecekan yang
-- mengembalikan 1 nilai). Dipakai oleh View, Trigger, dan Stored Procedure.
-- =============================================================================

DELIMITER $$

-- Function 1: Menghitung total jumlah film aktif di watchlist milik seorang user
drop function if exists TotalWatchlist$$
create function TotalWatchlist(id_user int) returns int reads sql data
begin
	declare jumlah int;
	select count(*) into jumlah
	from watchlist w
	join film f on w.film_id = f.id
	where w.user_id = id_user and f.deleted_at is null;
	return jumlah;
end$$

-- Function 2: Menghitung nilai rating rata-rata sebuah film (default 0.0)
drop function if exists AverageRating$$
create function AverageRating(id_film int) returns decimal(3,1) reads sql data
begin
	declare avg_rating decimal(3,1);
	select ifnull(avg(nilai), 0.0) into avg_rating from rating
	where film_id = id_film;
	return avg_rating;
end$$

-- Function 3: Mengecek apakah user sudah pernah memberi rating pada film tertentu
drop function if exists CekSudahRating$$
create function CekSudahRating(id_user int, id_film int) returns int reads sql data
begin
    declare jumlah int;
    select count(*) into jumlah from rating
    where user_id = id_user and film_id = id_film;
    return jumlah;
end$$

-- Function 4: Mengecek apakah username atau email sudah terdaftar (dipakai di RegistrasiUser)
drop function if exists CekDuplikatUser$$
create function CekDuplikatUser(p_username varchar(50), p_email varchar(100)) returns int reads sql data
begin
    declare jumlah int;
    select count(*) into jumlah from user
    where email = p_email or username = p_username;
    return jumlah;
end$$

-- Function 5: Memvalidasi login user dan mengembalikan ID user jika cocok (0 jika gagal)
drop function if exists ValidasiLoginUser$$
create function ValidasiLoginUser(p_akun varchar(100), p_password varchar(100)) returns int reads sql data
begin
    declare v_user_id int default 0;
    select ifnull(max(id), 0) into v_user_id from user
    where (email = p_akun or username = p_akun) and password = p_password;
    return v_user_id;
end$$

-- Function 6: Memvalidasi login admin dan mengembalikan ID admin jika cocok (0 jika gagal)
drop function if exists ValidasiLoginAdmin$$
create function ValidasiLoginAdmin(p_username varchar(50), p_password varchar(100)) returns int reads sql data
begin
    declare v_admin_id int default 0;
    select ifnull(max(id), 0) into v_admin_id from admin
    where username = p_username and password = p_password;
    return v_admin_id;
end$$

-- Function 7: Mengecek apakah judul film aktif sudah ada di database (dipakai di TambahFilm)
drop function if exists CekJudulFilm$$
create function CekJudulFilm(p_judul varchar(100)) returns int reads sql data
begin
    declare jumlah int;
    select count(*) into jumlah from film
    where judul = p_judul and deleted_at is null;
    return jumlah;
end$$

-- Function 8: Mengecek apakah film aktif dengan ID tertentu ada (dipakai di UbahFilm, HapusFilm, TambahGenreKeFilm)
drop function if exists CekFilmAda$$
create function CekFilmAda(p_film_id int) returns int reads sql data
begin
    declare jumlah int;
    select count(*) into jumlah from film
    where id = p_film_id and deleted_at is null;
    return jumlah;
end$$

-- Function 8b: Mengecek apakah film dengan ID tertentu berada di status soft delete (dipakai di RestoreFilm)
drop function if exists CekFilmTerhapus$$
create function CekFilmTerhapus(p_film_id int) returns int reads sql data
begin
    declare jumlah int;
    select count(*) into jumlah from film
    where id = p_film_id and deleted_at is not null;
    return jumlah;
end$$

-- Function 9: Mengecek apakah film sudah ada di watchlist user (dipakai di TambahWatchlist & HapusWatchlist)
drop function if exists CekSudahWatchlist$$
create function CekSudahWatchlist(p_user_id int, p_film_id int) returns int reads sql data
begin
    declare jumlah int;
    select count(*) into jumlah from watchlist
    where user_id = p_user_id and film_id = p_film_id;
    return jumlah;
end$$

-- Function 10: Mengecek apakah akun user dengan ID tertentu ada (dipakai di HapusAkun)
drop function if exists CekUserAda$$
create function CekUserAda(p_user_id int) returns int reads sql data
begin
    declare jumlah int;
    select count(*) into jumlah from user
    where id = p_user_id;
    return jumlah;
end$$

-- Function 11: Mengecek apakah akun admin dengan ID tertentu ada (dipakai di HapusAKunAdmin)
drop function if exists CekAdminAda$$
create function CekAdminAda(p_admin_id int) returns int reads sql data
begin
    declare jumlah int;
    select count(*) into jumlah from admin
    where id = p_admin_id;
    return jumlah;
end$$

-- Function 11b: Mengecek apakah admin masih memiliki/mengelola film (dipakai di HapusAKunAdmin)
drop function if exists CekAdminPunyaFilm$$
create function CekAdminPunyaFilm(p_admin_id int) returns int reads sql data
begin
    declare jumlah int;
    select count(*) into jumlah from film
    where admin_id = p_admin_id;
    return jumlah;
end$$

-- Function 12: Mengecek apakah relasi film dan genre sudah ada di tabel film_genre (dipakai di TambahGenreKeFilm)
drop function if exists CekRelasiGenre$$
create function CekRelasiGenre(p_film_id int, p_genre_id int) returns int reads sql data
begin
    declare jumlah int;
    select count(*) into jumlah from film_genre
    where film_id = p_film_id and genre_id = p_genre_id;
    return jumlah;
end$$

DELIMITER ;
