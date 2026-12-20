# ==============================================================================
# handlers/watchlist.py
# Berisi handler untuk melihat, menambah, dan menghapus film di watchlist user.
# 100% menggunakan CALL Stored Procedure; user_id diambil otomatis dari JWT Token.
# ==============================================================================

from fastapi import Depends, Query, status
from security import require_user
from database import get_db_cursor
from schemas import WatchlistRequest
from handlers.response import message

# Handler melihat daftar watchlist milik user yang sedang login via CALL GetUserWatchlist(user_id)
def get_my_watchlist(current_user: dict = Depends(require_user)):
    user_id = current_user["sub"]
    with get_db_cursor() as cursor:
        cursor.callproc("GetUserWatchlist", [user_id])
        rows = []
        for result in cursor.stored_results():
            rows = result.fetchall()
            break
        return {
            "success": True,
            "source": "Procedure GetUserWatchlist",
            "user_id": user_id,
            "total": len(rows),
            "data": rows,
        }

# Handler menambah film ke watchlist milik user yang sedang login via CALL TambahWatchlist(...)
def add_to_watchlist(req: WatchlistRequest, current_user: dict = Depends(require_user)):
    user_id = current_user["sub"]
    with get_db_cursor() as cursor:
        cursor.callproc("TambahWatchlist", [user_id, req.film_id])
        return message(
            status.HTTP_201_CREATED,
            f"Film ID {req.film_id} berhasil ditambahkan ke watchlist user ID {user_id} via procedure TambahWatchlist!",
            source="Procedure TambahWatchlist",
        )

# Handler menghapus film dari watchlist milik user yang sedang login via CALL HapusWatchlist(...)
def remove_from_watchlist(film_id: int = Query(..., description="ID film yang ingin dihapus dari watchlist"), current_user: dict = Depends(require_user)):
    user_id = current_user["sub"]
    with get_db_cursor() as cursor:
        cursor.callproc("HapusWatchlist", [user_id, film_id])
        return message(
            status.HTTP_200_OK,
            f"Film ID {film_id} berhasil dihapus dari watchlist user ID {user_id} via procedure HapusWatchlist!",
            source="Procedure HapusWatchlist",
        )
