# ==============================================================================
# handlers/auth.py
# Berisi handler autentikasi (Registrasi User, Login User, Login Admin)
# menggunakan Stored Procedure MySQL dan penerbitan JWT token ber-role.
# ==============================================================================

from fastapi import status
from security import create_access_token
from database import get_db_cursor
from schemas import UserRegisterRequest, UserLoginRequest, AdminLoginRequest
from handlers.response import message

# Handler registrasi akun user baru via Stored Procedure RegistrasiUser
def register_user(req: UserRegisterRequest):
    with get_db_cursor() as cursor:
        cursor.callproc("RegistrasiUser", [req.username, req.email, req.password])
        return message(
            status.HTTP_201_CREATED,
            "Registrasi user berhasil via procedure RegistrasiUser!",
            source="Procedure RegistrasiUser",
        )

# Handler login user (username atau email) via Stored Procedure LoginUser
# Mengembalikan JWT access_token dengan role = "user"
def login_user(req: UserLoginRequest):
    with get_db_cursor() as cursor:
        cursor.callproc("LoginUser", [req.akun, req.password])
        user_data = None
        for result in cursor.stored_results():
            rows = result.fetchall()
            if rows:
                user_data = rows[0]
                break

        token = create_access_token(
            account_id=user_data["id"],
            username=user_data["username"],
            role="user",
        )

        return {
            "success": True,
            "source": "Procedure LoginUser",
            "message": "Login user berhasil via procedure LoginUser!",
            "role": "user",
            "token_type": "bearer",
            "access_token": token,
            "data": user_data,
        }

# Handler login admin via Stored Procedure LoginAdmin
# Mengembalikan JWT access_token dengan role = "admin"
def login_admin(req: AdminLoginRequest):
    with get_db_cursor() as cursor:
        cursor.callproc("LoginAdmin", [req.username, req.password])
        admin_data = None
        for result in cursor.stored_results():
            rows = result.fetchall()
            if rows:
                admin_data = rows[0]
                break

        token = create_access_token(
            account_id=admin_data["id"],
            username=admin_data["username"],
            role="admin",
        )

        return {
            "success": True,
            "source": "Procedure LoginAdmin",
            "message": "Login admin berhasil via procedure LoginAdmin!",
            "role": "admin",
            "token_type": "bearer",
            "access_token": token,
            "data": admin_data,
        }
