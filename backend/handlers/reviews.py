# ==============================================================================
# handlers/reviews.py
# Berisi handler untuk melihat, memberi/memperbarui, dan menghapus rating & review.
# 100% menggunakan CALL Stored Procedure; user_id diambil otomatis dari JWT Token.
# ==============================================================================

from typing import Optional
from fastapi import Depends, Query, status
from security import require_user
from database import get_db_cursor
from schemas import ReviewCreateRequest
from handlers.response import message

# Handler daftar ulasan via CALL GetReviews(film_id, user_id)
def get_reviews(
    film_id: Optional[int] = Query(None, description="Filter ulasan berdasarkan ID film"),
    user_id: Optional[int] = Query(None, description="Filter ulasan berdasarkan ID user")
):
    with get_db_cursor() as cursor:
        cursor.callproc("GetReviews", [film_id, user_id])
        rows = []
        for result in cursor.stored_results():
            rows = result.fetchall()
            break
        return {
            "success": True,
            "source": "Procedure GetReviews",
            "total": len(rows),
            "data": rows,
        }

# Handler memberi/memperbarui ulasan & rating via CALL BeriUlasan(...)
# user_id diambil otomatis dari JWT Token User (hasil POST /api/auth/login)
def submit_review(req: ReviewCreateRequest, current_user: dict = Depends(require_user)):
    user_id = current_user["sub"]
    with get_db_cursor() as cursor:
        cursor.callproc("BeriUlasan", [user_id, req.film_id, req.nilai, req.isi_review])
        return message(
            status.HTTP_200_OK,
            f"Ulasan dan rating oleh user ID {user_id} berhasil diproses via procedure BeriUlasan!",
            source="Procedure BeriUlasan",
        )

# Handler menghapus ulasan & rating milik user yang sedang login via CALL HapusUlasan(...)
def delete_review(film_id: int = Query(..., description="ID film yang ulasannya ingin dihapus"), current_user: dict = Depends(require_user)):
    user_id = current_user["sub"]
    with get_db_cursor() as cursor:
        cursor.callproc("HapusUlasan", [user_id, film_id])
        return message(
            status.HTTP_200_OK,
            f"Ulasan dan rating user ID {user_id} pada film ID {film_id} berhasil dihapus via procedure HapusUlasan!",
            source="Procedure HapusUlasan",
        )
