-- =============================================================================
-- 02_Procedure.sql
-- Berisi seluruh Stored Procedure (Write & Read) untuk database 'ratingfilm'.
-- Aturan:
--   1. Seluruh validasi dilakukan di Procedure dengan memanggil Stored Function.
--   2. Seluruh pembacaan data di Procedure memanggil View (tanpa SELECT *).
--   3. Penghapusan parent (film/user) diserahkan ke Trigger (1 trigger = 1 child).
-- =============================================================================

DELIMITER $$

-- -----------------------------------------------------------------------------
-- #1: RegistrasiUser — Memanggil Function CekDuplikatUser()
-- -----------------------------------------------------------------------------
drop procedure if exists RegistrasiUser$$

create procedure RegistrasiUser(
    in p_username varchar(50),
    in p_email varchar(100),
    in p_password varchar(100)
)
begin
    declare cek_duplikat int;
    declare exit handler for sqlexception
    begin
        rollback;
        resignal;
    end;

    start transaction;

    if p_email not regexp '^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\\.[a-zA-Z]{2,}$' then
        rollback;
        signal sqlstate '45000' set message_text = 'Gagal: Format email tidak valid!';
    end if;

    -- Panggil Function CekDuplikatUser
    set cek_duplikat = CekDuplikatUser(p_username, p_email);

    if cek_duplikat > 0 then
        rollback;
        signal sqlstate '45000' set message_text = 'Gagal: Username atau Email sudah terdaftar!';
    else
        insert into user (username, email, password)
        values (p_username, p_email, p_password);
        commit;
    end if;
end$$

-- -----------------------------------------------------------------------------
-- #2: LoginUser — Memanggil Function ValidasiLoginUser() & View ViewUserProfil
-- -----------------------------------------------------------------------------
drop procedure if exists LoginUser$$

create procedure LoginUser(
    in p_akun varchar(100),
    in p_password varchar(100)
)
begin
    declare v_user_id int;
    declare exit handler for sqlexception
    begin
        rollback;
        resignal;
    end;

    start transaction;

    if p_akun like '%@%' and p_akun not regexp '^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\\.[a-zA-Z]{2,}$' then
        rollback;
        signal sqlstate '45000' set message_text = 'Gagal: Format penulisan email tidak valid!';
    end if;

    -- Panggil Function ValidasiLoginUser
    set v_user_id = ValidasiLoginUser(p_akun, p_password);

    if v_user_id = 0 then
        rollback;
        signal sqlstate '45000' set message_text = 'Gagal: Email/Username atau Password salah!';
    else
        -- Panggil View ViewUserProfil (tanpa kolom password)
        select id, username, email, create_at, update_at
        from ViewUserProfil
        where id = v_user_id;
        commit;
    end if;
end$$

-- -----------------------------------------------------------------------------
-- #3: LoginAdmin — Memanggil Function ValidasiLoginAdmin() & View ViewAdminProfil
-- -----------------------------------------------------------------------------
drop procedure if exists LoginAdmin$$

create procedure LoginAdmin(
    in p_username varchar(50),
    in p_password varchar(100)
)
begin
    declare v_admin_id int;
    declare exit handler for sqlexception
    begin
        rollback;
        resignal;
    end;

    start transaction;

    -- Panggil Function ValidasiLoginAdmin
    set v_admin_id = ValidasiLoginAdmin(p_username, p_password);

    if v_admin_id = 0 then
        rollback;
        signal sqlstate '45000' set message_text = 'Gagal: Username atau Password admin salah!';
    else
        -- Panggil View ViewAdminProfil (tanpa kolom password)
        select id, username, create_at
        from ViewAdminProfil
        where id = v_admin_id;
        commit;
    end if;
end$$

-- -----------------------------------------------------------------------------
-- #4: TambahFilm — Memanggil Function CekJudulFilm()
-- -----------------------------------------------------------------------------
drop procedure if exists TambahFilm$$

create procedure TambahFilm(
    in p_admin_id int,
    in p_judul varchar(100),
    in p_sutradara varchar(100),
    in p_pemeran varchar(100),
    in p_tahun_rilis int,
    in p_sinopsis varchar(500)
)
begin
    declare cek_duplikat int;
    declare exit handler for sqlexception
    begin
        rollback;
        resignal;
    end;

    start transaction;

    -- Panggil Function CekJudulFilm
    set cek_duplikat = CekJudulFilm(p_judul);

    if cek_duplikat > 0 then
        rollback;
        signal sqlstate '45000' set message_text = 'Gagal: Film dengan judul ini sudah ada di database!';
    else
        insert into film (admin_id, judul, sutradara, pemeran, tahun_rilis, sinopsis)
        values (p_admin_id, p_judul, p_sutradara, p_pemeran, p_tahun_rilis, p_sinopsis);
        commit;
    end if;
end$$

-- -----------------------------------------------------------------------------
-- #5: BeriUlasan — Memanggil Function CekFilmAda() & CekSudahRating()
-- -----------------------------------------------------------------------------
drop procedure if exists BeriUlasan$$

create procedure BeriUlasan(
    in p_user_id int,
    in p_film_id int,
    in p_nilai int,
    in p_isi_review varchar(250)
)
begin
    declare sudah_rating int;
    declare exit handler for sqlexception
    begin
        rollback;
        resignal;
    end;

    start transaction;

    if CekFilmAda(p_film_id) = 0 then
        rollback;
        signal sqlstate '45000' set message_text = 'Gagal: Film tidak ditemukan!';
    end if;

    -- Panggil Function CekSudahRating
    set sudah_rating = CekSudahRating(p_user_id, p_film_id);

    if sudah_rating > 0 then
        update rating set nilai = p_nilai, update_at = CURRENT_TIMESTAMP()
        where user_id = p_user_id and film_id = p_film_id;

        update review set isi_review = p_isi_review, update_at = CURRENT_TIMESTAMP()
        where user_id = p_user_id and film_id = p_film_id;
    else
        insert into rating (user_id, film_id, nilai) values (p_user_id, p_film_id, p_nilai);
        insert into review (user_id, film_id, isi_review) values (p_user_id, p_film_id, p_isi_review);
    end if;
    commit;
end$$

-- -----------------------------------------------------------------------------
-- #6: HapusUlasan — Memanggil Function CekSudahRating()
-- -----------------------------------------------------------------------------
drop procedure if exists HapusUlasan$$

create procedure HapusUlasan(
    in p_user_id int,
    in p_film_id int
)
begin
    declare exit handler for sqlexception
    begin
        rollback;
        resignal;
    end;

    start transaction;

    -- Panggil Function CekSudahRating
    if CekSudahRating(p_user_id, p_film_id) = 0 then
        rollback;
        signal sqlstate '45000' set message_text = 'Gagal: Anda belum memberikan ulasan pada film ini!';
    else
        delete from review where user_id = p_user_id and film_id = p_film_id;
        delete from rating where user_id = p_user_id and film_id = p_film_id;
        commit;
    end if;
end$$

-- -----------------------------------------------------------------------------
-- #7: TambahWatchlist — Memanggil Function CekFilmAda() & CekSudahWatchlist()
-- -----------------------------------------------------------------------------
drop procedure if exists TambahWatchlist$$

create procedure TambahWatchlist(
    in p_user_id int,
    in p_film_id int
)
begin
    declare exit handler for sqlexception
    begin
        rollback;
        resignal;
    end;

    start transaction;

    if CekFilmAda(p_film_id) = 0 then
        rollback;
        signal sqlstate '45000' set message_text = 'Gagal: Film tidak ditemukan!';
    end if;

    -- Panggil Function CekSudahWatchlist
    if CekSudahWatchlist(p_user_id, p_film_id) > 0 then
        rollback;
        signal sqlstate '45000' set message_text = 'Gagal: Film sudah ada di watchlist user ini.';
    else
        insert into watchlist (user_id, film_id) values (p_user_id, p_film_id);
        commit;
    end if;
end$$

-- -----------------------------------------------------------------------------
-- #8: HapusWatchlist — Memanggil Function CekSudahWatchlist()
-- -----------------------------------------------------------------------------
drop procedure if exists HapusWatchlist$$

create procedure HapusWatchlist(
    in p_user_id int,
    in p_film_id int
)
begin
    declare exit handler for sqlexception
    begin
        rollback;
        resignal;
    end;

    start transaction;

    -- Panggil Function CekSudahWatchlist
    if CekSudahWatchlist(p_user_id, p_film_id) = 0 then
        rollback;
        signal sqlstate '45000' set message_text = 'Gagal: Film tersebut tidak ada di watchlist Anda!';
    else
        delete from watchlist where user_id = p_user_id and film_id = p_film_id;
        commit;
    end if;
end$$

-- -----------------------------------------------------------------------------
-- #9: UbahFilm — Memanggil Function CekFilmAda()
-- -----------------------------------------------------------------------------
drop procedure if exists UbahFilm$$

create procedure UbahFilm(
    in p_film_id int,
    in p_judul varchar(100),
    in p_sutradara varchar(100),
    in p_pemeran varchar(100),
    in p_tahun_rilis int,
    in p_sinopsis varchar(500)
)
begin
    declare exit handler for sqlexception
    begin
        rollback;
        resignal;
    end;

    start transaction;

    -- Panggil Function CekFilmAda
    if CekFilmAda(p_film_id) = 0 then
        rollback;
        signal sqlstate '45000' set message_text = 'Gagal: Film tidak ditemukan!';
    else
        update film
        set judul = p_judul,
            sutradara = p_sutradara,
            pemeran = p_pemeran,
            tahun_rilis = p_tahun_rilis,
            sinopsis = p_sinopsis
        where id = p_film_id;
        commit;
    end if;
end$$

-- -----------------------------------------------------------------------------
-- #10: HapusFilm (SOFT DELETE) — Memanggil Function CekFilmAda()
-- Menandai film sebagai terhapus (deleted_at = CURRENT_TIMESTAMP()) tanpa
-- menghilangkan data fisik, sehingga bisa dipulihkan kembali via RestoreFilm.
-- -----------------------------------------------------------------------------
drop procedure if exists HapusFilm$$

create procedure HapusFilm(
    in p_film_id int
)
begin
    declare exit handler for sqlexception
    begin
        rollback;
        resignal;
    end;

    start transaction;

    -- Panggil Function CekFilmAda
    if CekFilmAda(p_film_id) = 0 then
        rollback;
        signal sqlstate '45000' set message_text = 'Gagal: Film tidak ditemukan atau sudah dihapus!';
    else
        update film
        set deleted_at = CURRENT_TIMESTAMP()
        where id = p_film_id;
        commit;
    end if;
end$$

-- -----------------------------------------------------------------------------
-- #10b: RestoreFilm — Memulihkan film yang di-soft delete (Khusus Admin)
-- Memanggil Function CekFilmTerhapus()
-- -----------------------------------------------------------------------------
drop procedure if exists RestoreFilm$$

create procedure RestoreFilm(
    in p_film_id int
)
begin
    declare exit handler for sqlexception
    begin
        rollback;
        resignal;
    end;

    start transaction;

    if CekFilmTerhapus(p_film_id) = 0 then
        rollback;
        signal sqlstate '45000' set message_text = 'Gagal: Film tidak ditemukan di daftar terhapus!';
    else
        update film
        set deleted_at = null
        where id = p_film_id;
        commit;
    end if;
end$$

-- -----------------------------------------------------------------------------
-- #10c: GetDeletedFilms — Menampilkan daftar film terhapus (ViewFilmTerhapus)
-- -----------------------------------------------------------------------------
drop procedure if exists GetDeletedFilms$$

create procedure GetDeletedFilms()
begin
    select film_id, judul, sutradara, pemeran, tahun_rilis, sinopsis, average_rating, deleted_at
    from ViewFilmTerhapus
    order by deleted_at desc;
end$$

-- -----------------------------------------------------------------------------
-- #10d: HapusFilmPermanen (HARD DELETE) — Hapus fisik permanen (Khusus Admin)
-- Menghapus child (watchlist, review, rating) secara eksplisit dalam 1 transaksi
-- sebelum menghapus parent 'film' (tanpa Trigger hapus child).
-- -----------------------------------------------------------------------------
drop procedure if exists HapusFilmPermanen$$

create procedure HapusFilmPermanen(
    in p_film_id int
)
begin
    declare cek_ada int;
    declare exit handler for sqlexception
    begin
        rollback;
        resignal;
    end;

    start transaction;
    set cek_ada = CekFilmAda(p_film_id) + CekFilmTerhapus(p_film_id);

    if cek_ada = 0 then
        rollback;
        signal sqlstate '45000' set message_text = 'Gagal: Film tidak ditemukan!';
    else
        delete from watchlist where film_id = p_film_id;
        delete from review where film_id = p_film_id;
        delete from rating where film_id = p_film_id;
        delete from film where id = p_film_id;
        commit;
    end if;
end$$

-- -----------------------------------------------------------------------------
-- #11: HapusAkun — Memanggil Function CekUserAda()
-- Menghapus child (watchlist, review, rating) secara eksplisit dalam 1 transaksi
-- sebelum menghapus parent 'user' (tanpa Trigger hapus child).
-- -----------------------------------------------------------------------------
drop procedure if exists HapusAkun$$

create procedure HapusAkun(
    in p_user_id int
)
begin
    declare exit handler for sqlexception
    begin
        rollback;
        resignal;
    end;

    start transaction;

    -- Panggil Function CekUserAda
    if CekUserAda(p_user_id) = 0 then
        rollback;
        signal sqlstate '45000' set message_text = 'Gagal: Akun user tidak ditemukan!';
    else
        delete from watchlist where user_id = p_user_id;
        delete from review where user_id = p_user_id;
        delete from rating where user_id = p_user_id;
        delete from user where id = p_user_id;
        commit;
    end if;
end$$

-- -----------------------------------------------------------------------------
-- #12: HapusAKunAdmin — Memanggil Function CekAdminAda() & CekAdminPunyaFilm()
-- Menolak penghapusan jika admin masih mengelola film agar tidak melanggar FK.
-- -----------------------------------------------------------------------------
drop procedure if exists HapusAKunAdmin$$

create procedure HapusAKunAdmin(
    in p_admin_id int
)
begin
    declare exit handler for sqlexception
    begin
        rollback;
        resignal;
    end;

    start transaction;

    -- Panggil Function CekAdminAda
    if CekAdminAda(p_admin_id) = 0 then
        rollback;
        signal sqlstate '45000' set message_text = 'Gagal: Akun admin tidak ditemukan!';
    -- Panggil Function CekAdminPunyaFilm
    elseif CekAdminPunyaFilm(p_admin_id) > 0 then
        rollback;
        signal sqlstate '45000' set message_text = 'Gagal: Admin tidak bisa dihapus karena masih mengelola film!';
    else
        delete from admin where id = p_admin_id;
        commit;
    end if;
end$$

-- -----------------------------------------------------------------------------
-- #13: FilterFilmByGenre — Memanggil View FilmLengkapDenganGenre
-- -----------------------------------------------------------------------------
drop procedure if exists FilterFilmByGenre$$

create procedure FilterFilmByGenre(
    in p_genre varchar(100)
)
begin
    declare exit handler for sqlexception
    begin
        rollback;
        resignal;
    end;

    start transaction;
    select film_id, judul, genre, sutradara, pemeran, tahun_rilis, sinopsis, average_rating
    from FilmLengkapDenganGenre
    where genre like concat('%', p_genre, '%')
    order by average_rating desc;
    commit;
end$$

-- -----------------------------------------------------------------------------
-- #14: TambahGenreKeFilm — Memanggil Function CekFilmAda() & CekRelasiGenre()
-- -----------------------------------------------------------------------------
drop procedure if exists TambahGenreKeFilm$$

create procedure TambahGenreKeFilm(
    in p_film_id int,
    in p_nama_genre varchar(50)
)
begin
    declare v_genre_id int;
    declare exit handler for sqlexception
    begin
        rollback;
        resignal;
    end;

    start transaction;

    if CekFilmAda(p_film_id) = 0 then
        rollback;
        signal sqlstate '45000' set message_text = 'Gagal: Film tidak ditemukan!';
    end if;

    select max(id) into v_genre_id from genre where nama_genre = p_nama_genre;

    if v_genre_id is null then
        insert into genre (nama_genre) values (p_nama_genre);
        set v_genre_id = LAST_INSERT_ID();
    end if;

    -- Panggil Function CekRelasiGenre
    if CekRelasiGenre(p_film_id, v_genre_id) = 0 then
        insert into film_genre (film_id, genre_id) values (p_film_id, v_genre_id);
    end if;

    commit;
end$$

-- =============================================================================
-- READ STORED PROCEDURES — SEMUA MEMANGGIL VIEW (TANPA SELECT *)
-- =============================================================================

-- #15: GetAllFilms — Memanggil View FilmLengkapDenganGenre
drop procedure if exists GetAllFilms$$
create procedure GetAllFilms()
begin
    select film_id, judul, genre, sutradara, pemeran, tahun_rilis, sinopsis, average_rating
    from FilmLengkapDenganGenre
    order by average_rating desc;
end$$

-- #16: GetPopularFilms — Memanggil View ViewFilmPopuler (yang memanggil Function AverageRating)
drop procedure if exists GetPopularFilms$$
create procedure GetPopularFilms()
begin
    select film_id, judul_film, tahun_rilis, rating_rata_rata, jumlah_pemberi_rating, jumlah_review
    from ViewFilmPopuler
    order by rating_rata_rata desc, jumlah_pemberi_rating desc
    limit 10;
end$$

-- #17: GetFilmSummaryRatings — Memanggil View FilmWithAverageRating
drop procedure if exists GetFilmSummaryRatings$$
create procedure GetFilmSummaryRatings()
begin
    select id, judul, sutradara, pemeran, tahun_rilis, sinopsis, average_rating
    from FilmWithAverageRating
    order by average_rating desc;
end$$

-- #18: GetFilmDetail — Memanggil View FilmLengkapDenganGenre & ViewDetailReview
drop procedure if exists GetFilmDetail$$
create procedure GetFilmDetail(
    in p_film_id int
)
begin
    select film_id, judul, genre, sutradara, pemeran, tahun_rilis, sinopsis, average_rating
    from FilmLengkapDenganGenre
    where film_id = p_film_id;

    select user_id, nama_user, rating_diberikan, isi_review, tanggal_review
    from ViewDetailReview
    where film_id = p_film_id
    order by tanggal_review desc;
end$$

-- #19: GetReviews — Memanggil View ViewDetailReview
drop procedure if exists GetReviews$$
create procedure GetReviews(
    in p_film_id int,
    in p_user_id int
)
begin
    select film_id, judul_film, user_id, nama_user, rating_diberikan, isi_review, tanggal_review
    from ViewDetailReview
    where (p_film_id is null or film_id = p_film_id)
      and (p_user_id is null or user_id = p_user_id)
    order by tanggal_review desc;
end$$

-- #20: GetUserWatchlist — Memanggil View DaftarWatchlistUser
drop procedure if exists GetUserWatchlist$$
create procedure GetUserWatchlist(
    in p_user_id int
)
begin
    select film_id, judul_film, tanggal_ditambahkan
    from DaftarWatchlistUser
    where user_id = p_user_id
    order by tanggal_ditambahkan desc;
end$$

-- #21: GetAllUsersActivity — Memanggil View AktivitasUser (yang memanggil Function TotalWatchlist)
drop procedure if exists GetAllUsersActivity$$
create procedure GetAllUsersActivity()
begin
    select user_id, nama_user, email_user, total_rating_diberikan, total_review_ditulis, total_film_di_watchlist
    from AktivitasUser;
end$$

-- #22: GetUserActivity — Memanggil View AktivitasUser (yang memanggil Function TotalWatchlist)
drop procedure if exists GetUserActivity$$
create procedure GetUserActivity(
    in p_user_id int
)
begin
    select user_id, nama_user, email_user, total_rating_diberikan, total_review_ditulis, total_film_di_watchlist
    from AktivitasUser
    where user_id = p_user_id;
end$$

-- #23: HealthCheck — Cek koneksi database via Procedure
drop procedure if exists HealthCheck$$
create procedure HealthCheck()
begin
    select 1 + 1 as health;
end$$

-- #24: CariFilm — Mencari film berdasarkan kata kunci (judul, sutradara, pemeran, atau genre)
-- Memanggil View FilmLengkapDenganGenre tanpa SELECT *
drop procedure if exists CariFilm$$
create procedure CariFilm(
    in p_keyword varchar(100)
)
begin
    select film_id, judul, genre, sutradara, pemeran, tahun_rilis, sinopsis, average_rating
    from FilmLengkapDenganGenre
    where judul like concat('%', p_keyword, '%')
       or sutradara like concat('%', p_keyword, '%')
       or pemeran like concat('%', p_keyword, '%')
       or genre like concat('%', p_keyword, '%')
    order by average_rating desc;
end$$

DELIMITER ;
