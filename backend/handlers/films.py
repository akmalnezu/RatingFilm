# ==============================================================================
# handlers/films.py
# Berisi handler untuk katalog film, filter genre, film populer, detail film,
# serta CRUD film & penambahan genre oleh Admin.
# 100% menggunakan CALL Stored Procedure (ZERO SELECT di API).
# ==============================================================================

from typing import Optional
from fastapi import Depends, HTTPException, Query, status
from security import require_admin
from database import get_db_cursor
from schemas import FilmCreateRequest, FilmUpdateRequest, FilmGenreRequest
from handlers.response import message

# Handler daftar film:
# - Jika query ?q=... diisi     -> CALL CariFilm(q) (cari by judul/sutradara/pemeran/genre)
# - Jika query ?genre=... diisi -> CALL FilterFilmByGenre(genre)
# - Jika tanpa parameter        -> CALL GetAllFilms()
def get_films(
    q: Optional[str] = Query(None, description="Cari film berdasarkan judul, sutradara, pemeran, atau genre (CALL CariFilm)"),
    genre: Optional[str] = Query(None, description="Filter genre via Stored Procedure FilterFilmByGenre"),
):
    with get_db_cursor() as cursor:
        if q:
            cursor.callproc("CariFilm", [q])
            films = []
            for result in cursor.stored_results():
                films = result.fetchall()
                break
            return {
                "success": True,
                "source": "Procedure CariFilm",
                "search": {"q": q},
                "total": len(films),
                "data": films,
            }

        if genre:
            cursor.callproc("FilterFilmByGenre", [genre])
            films = []
            for result in cursor.stored_results():
                films = result.fetchall()
                break
            return {
                "success": True,
                "source": "Procedure FilterFilmByGenre",
                "filter": {"genre": genre},
                "total": len(films),
                "data": films,
            }

        cursor.callproc("GetAllFilms")
        rows = []
        for result in cursor.stored_results():
            rows = result.fetchall()
            break
        return {
            "success": True,
            "source": "Procedure GetAllFilms",
            "total": len(rows),
            "data": rows,
        }

# Handler 10 film terpopuler via CALL GetPopularFilms()
def get_popular_films():
    with get_db_cursor() as cursor:
        cursor.callproc("GetPopularFilms")
        rows = []
        for result in cursor.stored_results():
            rows = result.fetchall()
            break
        return {
            "success": True,
            "source": "Procedure GetPopularFilms",
            "total": len(rows),
            "data": rows,
        }

# Handler ringkasan film beserta rating rata-rata via CALL GetFilmSummaryRatings()
def get_films_with_average_rating():
    with get_db_cursor() as cursor:
        cursor.callproc("GetFilmSummaryRatings")
        rows = []
        for result in cursor.stored_results():
            rows = result.fetchall()
            break
        return {
            "success": True,
            "source": "Procedure GetFilmSummaryRatings",
            "total": len(rows),
            "data": rows,
        }

# Handler detail 1 film beserta ulasannya via CALL GetFilmDetail(film_id)
def get_film_detail(film_id: int):
    with get_db_cursor() as cursor:
        cursor.callproc("GetFilmDetail", [film_id])
        results = [res.fetchall() for res in cursor.stored_results()]
        film_rows = results[0] if len(results) > 0 else []
        review_rows = results[1] if len(results) > 1 else []

        if not film_rows:
            raise HTTPException(status_code=404, detail="Film tidak ditemukan!")

        data = dict(film_rows[0])
        data["reviews"] = review_rows
        return {
            "success": True,
            "source": "Procedure GetFilmDetail",
            "data": data,
        }

# Handler tambah film baru oleh Admin via CALL TambahFilm(...)
# admin_id diambil otomatis dari JWT Token Admin (hasil POST /api/auth/admin/login)
def create_film(req: FilmCreateRequest, current_admin: dict = Depends(require_admin)):
    admin_id = current_admin["sub"]
    with get_db_cursor() as cursor:
        cursor.callproc(
            "TambahFilm",
            [admin_id, req.judul, req.sutradara, req.pemeran, req.tahun_rilis, req.sinopsis]
        )
        return message(
            status.HTTP_201_CREATED,
            f"Film berhasil ditambahkan oleh admin ID {admin_id} via procedure TambahFilm!",
            source="Procedure TambahFilm",
        )

# Handler ubah data film oleh Admin via CALL UbahFilm(...)
def update_film(film_id: int, req: FilmUpdateRequest, current_admin: dict = Depends(require_admin)):
    with get_db_cursor() as cursor:
        cursor.callproc(
            "UbahFilm",
            [film_id, req.judul, req.sutradara, req.pemeran, req.tahun_rilis, req.sinopsis]
        )
        return message(
            status.HTTP_200_OK,
            "Data film berhasil diubah via procedure UbahFilm!",
            source="Procedure UbahFilm",
        )

# Handler soft delete film oleh Admin via CALL HapusFilm(...)
# Menandai deleted_at = CURRENT_TIMESTAMP() tanpa menghapus fisik data
def delete_film(film_id: int, current_admin: dict = Depends(require_admin)):
    with get_db_cursor() as cursor:
        cursor.callproc("HapusFilm", [film_id])
        return message(
            status.HTTP_200_OK,
            f"Film ID {film_id} berhasil di-soft delete via procedure HapusFilm (bisa dipulihkan lewat Restore)!",
            source="Procedure HapusFilm",
        )

# Handler memulihkan film yang sudah di-soft delete oleh Admin via CALL RestoreFilm(...)
def restore_film(film_id: int, current_admin: dict = Depends(require_admin)):
    with get_db_cursor() as cursor:
        cursor.callproc("RestoreFilm", [film_id])
        return message(
            status.HTTP_200_OK,
            f"Film ID {film_id} berhasil dipulihkan via procedure RestoreFilm!",
            source="Procedure RestoreFilm",
        )

# Handler melihat daftar film yang sudah di-soft delete (Trash) oleh Admin via CALL GetDeletedFilms()
def get_deleted_films(current_admin: dict = Depends(require_admin)):
    with get_db_cursor() as cursor:
        cursor.callproc("GetDeletedFilms")
        rows = []
        for result in cursor.stored_results():
            rows = result.fetchall()
            break
        return {
            "success": True,
            "source": "Procedure GetDeletedFilms",
            "total": len(rows),
            "data": rows,
        }

# Handler hapus permanen (Hard Delete) film oleh Admin via CALL HapusFilmPermanen(...)
# Child rows (watchlist, review, rating) dihapus eksplisit di dalam transaksi Stored Procedure
def delete_film_permanent(film_id: int, current_admin: dict = Depends(require_admin)):
    with get_db_cursor() as cursor:
        cursor.callproc("HapusFilmPermanen", [film_id])
        return message(
            status.HTTP_200_OK,
            f"Film ID {film_id} berhasil dihapus permanen (Hard Delete) via procedure HapusFilmPermanen!",
            source="Procedure HapusFilmPermanen",
        )

# Handler tambah genre ke film tertentu oleh Admin via CALL TambahGenreKeFilm(...)
def add_genre_to_film(film_id: int, req: FilmGenreRequest, current_admin: dict = Depends(require_admin)):
    with get_db_cursor() as cursor:
        cursor.callproc("TambahGenreKeFilm", [film_id, req.nama_genre])
        return message(
            status.HTTP_200_OK,
            f"Genre '{req.nama_genre}' berhasil ditambahkan ke film ID {film_id}!",
            source="Procedure TambahGenreKeFilm",
        )
