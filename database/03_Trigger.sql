-- =============================================================================
-- 03_Trigger.sql
-- Berisi Trigger otomatis pada tabel rating untuk sinkronisasi nilai rata-rata
-- film dan penghapusan watchlist.
-- Catatan: Penghapusan child saat menghapus parent (film/user) TIDAK dilakukan
-- di Trigger, melainkan secara eksplisit di dalam Stored Procedure (ACID).
-- =============================================================================

DELIMITER $$

-- Bersihkan trigger hapus-child lama jika masih ada di database
drop trigger if exists BeforeDeleteFilm$$
drop trigger if exists BeforeDeleteFilm_HapusRating$$
drop trigger if exists BeforeDeleteFilm_HapusReview$$
drop trigger if exists BeforeDeleteFilm_HapusWatchlist$$
drop trigger if exists BeforeDeleteUser$$
drop trigger if exists BeforeDeleteUser_HapusRating$$
drop trigger if exists BeforeDeleteUser_HapusReview$$
drop trigger if exists BeforeDeleteUser_HapusWatchlist$$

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

DELIMITER ;
