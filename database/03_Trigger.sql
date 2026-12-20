-- =============================================================================
-- 03_Trigger.sql
-- Berisi Trigger otomatis pada tabel rating, film, dan user.
-- Aturan:
--   - Validasi dilakukan di Procedure (bukan Trigger).
--   - Untuk penghapusan parent yang memiliki child: 1 TRIGGER HAPUS 1 CHILD.
-- =============================================================================

DELIMITER $$

-- -----------------------------------------------------------------------------
-- TRIGGER SINKRONISASI RATING & WATCHLIST
-- -----------------------------------------------------------------------------

-- Trigger 1: Setelah insert rating, update rating rata-rata film & hapus film dari watchlist user
drop trigger if exists AfterInsertRating$$
create trigger AfterInsertRating
after insert on rating
for each row
begin
    update film set rating = AverageRating(new.film_id)
    where id = new.film_id;

    delete from watchlist
    where user_id = new.user_id and film_id = new.film_id;
end$$

-- Trigger 2: Setelah update rating, update rating rata-rata film di tabel film
drop trigger if exists AfterUpdateRating$$
create trigger AfterUpdateRating
after update on rating
for each row
begin
    update film set rating = AverageRating(new.film_id)
    where id = new.film_id;
end$$

-- Trigger 3: Setelah delete rating, update rating rata-rata film di tabel film
drop trigger if exists AfterDeleteRating$$
create trigger AfterDeleteRating
after delete on rating
for each row
begin
    update film set rating = AverageRating(old.film_id)
    where id = old.film_id;
end$$

-- -----------------------------------------------------------------------------
-- TRIGGER HAPUS PARENT 'film' -> 1 TRIGGER HAPUS 1 CHILD
-- -----------------------------------------------------------------------------
drop trigger if exists BeforeDeleteFilm$$

-- Trigger 4a: Sebelum film dihapus, hapus child pada tabel 'rating'
drop trigger if exists BeforeDeleteFilm_HapusRating$$
create trigger BeforeDeleteFilm_HapusRating
before delete on film
for each row
begin
    delete from rating where film_id = old.id;
end$$

-- Trigger 4b: Sebelum film dihapus, hapus child pada tabel 'review'
drop trigger if exists BeforeDeleteFilm_HapusReview$$
create trigger BeforeDeleteFilm_HapusReview
before delete on film
for each row
begin
    delete from review where film_id = old.id;
end$$

-- Trigger 4c: Sebelum film dihapus, hapus child pada tabel 'watchlist'
drop trigger if exists BeforeDeleteFilm_HapusWatchlist$$
create trigger BeforeDeleteFilm_HapusWatchlist
before delete on film
for each row
begin
    delete from watchlist where film_id = old.id;
end$$

-- -----------------------------------------------------------------------------
-- TRIGGER HAPUS PARENT 'user' -> 1 TRIGGER HAPUS 1 CHILD
-- -----------------------------------------------------------------------------
drop trigger if exists BeforeDeleteUser$$

-- Trigger 5a: Sebelum user dihapus, hapus child pada tabel 'rating'
drop trigger if exists BeforeDeleteUser_HapusRating$$
create trigger BeforeDeleteUser_HapusRating
before delete on user
for each row
begin
    delete from rating where user_id = old.id;
end$$

-- Trigger 5b: Sebelum user dihapus, hapus child pada tabel 'review'
drop trigger if exists BeforeDeleteUser_HapusReview$$
create trigger BeforeDeleteUser_HapusReview
before delete on user
for each row
begin
    delete from review where user_id = old.id;
end$$

-- Trigger 5c: Sebelum user dihapus, hapus child pada tabel 'watchlist'
drop trigger if exists BeforeDeleteUser_HapusWatchlist$$
create trigger BeforeDeleteUser_HapusWatchlist
before delete on user
for each row
begin
    delete from watchlist where user_id = old.id;
end$$

DELIMITER ;
