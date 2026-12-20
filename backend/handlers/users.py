# ==============================================================================
# handlers/users.py
# Berisi handler untuk melihat ringkasan aktivitas user serta menghapus akun.
# 100% menggunakan CALL Stored Procedure; alur ID diambil dari JWT Token.
# ==============================================================================

from fastapi import Depends, HTTPException, status
from security import require_admin, require_user
from database import get_db_cursor
from handlers.response import message

# Handler ringkasan aktivitas seluruh user (Khusus Admin) via CALL GetAllUsersActivity()
def get_all_users_activity(current_admin: dict = Depends(require_admin)):
    with get_db_cursor() as cursor:
        cursor.callproc("GetAllUsersActivity")
        rows = []
        for result in cursor.stored_results():
            rows = result.fetchall()
            break
        return {
            "success": True,
            "source": "Procedure GetAllUsersActivity",
            "total": len(rows),
            "data": rows,
        }

# Handler ringkasan aktivitas user yang sedang login via CALL GetUserActivity(user_id)
def get_my_activity(current_user: dict = Depends(require_user)):
    user_id = current_user["sub"]
    with get_db_cursor() as cursor:
        cursor.callproc("GetUserActivity", [user_id])
        rows = []
        for result in cursor.stored_results():
            rows = result.fetchall()
            break
        if not rows:
            raise HTTPException(status_code=404, detail="Aktivitas user tidak ditemukan!")

        return {
            "success": True,
            "source": "Procedure GetUserActivity",
            "data": rows[0],
        }

# Handler menghapus akun user yang sedang login via CALL HapusAkun(user_id)
# Child rows (rating, review, watchlist) dihapus otomatis oleh 3 Trigger terpisah
def delete_my_account(current_user: dict = Depends(require_user)):
    user_id = current_user["sub"]
    with get_db_cursor() as cursor:
        cursor.callproc("HapusAkun", [user_id])
        return message(
            status.HTTP_200_OK,
            f"Akun user ID {user_id} berhasil dihapus via procedure HapusAkun (child dibersihkan oleh Trigger)!",
            source="Procedure HapusAkun",
        )

# Handler menghapus akun admin (Khusus Admin) via CALL HapusAKunAdmin(admin_id)
def delete_admin_account(admin_id: int, current_admin: dict = Depends(require_admin)):
    with get_db_cursor() as cursor:
        cursor.callproc("HapusAKunAdmin", [admin_id])
        return message(
            status.HTTP_200_OK,
            f"Akun admin ID {admin_id} berhasil dihapus via procedure HapusAKunAdmin!",
            source="Procedure HapusAKunAdmin",
        )
