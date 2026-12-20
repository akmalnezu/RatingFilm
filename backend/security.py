# ==============================================================================
# security.py
# Mengatur pembuatan & verifikasi token JWT (HMAC-SHA256) serta pembatasan
# hak akses berbasis Role (RBAC: 'user' vs 'admin').
# Setara dengan src/auth.rs pada struktur referensi esport_api.
# ==============================================================================

import base64
import hashlib
import hmac
import json
import os
import time
from fastapi import Depends, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from database import load_env_file

# Pastikan konfigurasi .env sudah dimuat
load_env_file()

# Secret key wajib dibaca dari file .env (tanpa hardcoded fallback di kode)
JWT_SECRET = os.getenv("JWT_SECRET")
if not JWT_SECRET or len(JWT_SECRET) < 32:
    raise RuntimeError("JWT_SECRET wajib diatur di file .env dengan panjang minimal 32 karakter!")

JWT_EXPIRE_SECONDS = int(os.getenv("JWT_EXPIRE_SECONDS", "86400"))  # Default 24 jam

# Skema keamanan Bearer Token agar tombol "Authorize" muncul otomatis di Swagger UI (/docs)
bearer_scheme = HTTPBearer(auto_error=False)


# Helper encode base64url tanpa padding '=' (standar JWT RFC 7519)
def _b64url_encode(data: bytes) -> str:
    return base64.urlsafe_b64encode(data).rstrip(b"=").decode("utf-8")


# Helper decode base64url dengan mengembalikan padding '='
def _b64url_decode(data: str) -> bytes:
    padding = "=" * (-len(data) % 4)
    return base64.urlsafe_b64decode(data + padding)


# Membuat JWT token (HS256) yang menyimpan id, username, dan role ('user' atau 'admin')
def create_access_token(account_id: int, username: str, role: str) -> str:
    now = int(time.time())
    header = {"alg": "HS256", "typ": "JWT"}
    payload = {
        "sub": account_id,
        "username": username,
        "role": role,
        "iat": now,
        "exp": now + JWT_EXPIRE_SECONDS,
    }

    header_b64 = _b64url_encode(json.dumps(header, separators=(",", ":")).encode("utf-8"))
    payload_b64 = _b64url_encode(json.dumps(payload, separators=(",", ":")).encode("utf-8"))
    signing_input = f"{header_b64}.{payload_b64}".encode("utf-8")

    signature = hmac.new(JWT_SECRET.encode("utf-8"), signing_input, hashlib.sha256).digest()
    signature_b64 = _b64url_encode(signature)

    return f"{header_b64}.{payload_b64}.{signature_b64}"


# Memverifikasi keaslian tanda tangan & masa berlaku token JWT
def verify_access_token(token: str) -> dict:
    try:
        parts = token.split(".")
        if len(parts) != 3:
            raise ValueError("Format token tidak valid")

        header_b64, payload_b64, signature_b64 = parts
        signing_input = f"{header_b64}.{payload_b64}".encode("utf-8")
        expected_sig = hmac.new(JWT_SECRET.encode("utf-8"), signing_input, hashlib.sha256).digest()

        if not hmac.compare_digest(_b64url_encode(expected_sig), signature_b64):
            raise ValueError("Tanda tangan token tidak cocok")

        payload = json.loads(_b64url_decode(payload_b64).decode("utf-8"))

        if payload.get("exp", 0) < int(time.time()):
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail="Token sudah kedaluwarsa, silakan login ulang!",
            )

        return payload
    except HTTPException:
        raise
    except Exception:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Token tidak valid! Silakan login terlebih dahulu.",
        )


# Dependency: Wajib login (bisa role 'user' maupun 'admin')
def require_auth(credentials: HTTPAuthorizationCredentials = Depends(bearer_scheme)) -> dict:
    if credentials is None or not credentials.credentials:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Akses ditolak: Anda harus login terlebih dahulu (Bearer Token diperlukan).",
        )
    return verify_access_token(credentials.credentials)


# Dependency: KHUSUS ADMIN — User biasa otomatis ditolak dengan HTTP 403 Forbidden
def require_admin(current_user: dict = Depends(require_auth)) -> dict:
    if current_user.get("role") != "admin":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Akses ditolak: Endpoint ini khusus untuk Admin!",
        )
    return current_user


# Dependency: KHUSUS USER — Admin tidak bisa memakai endpoint khusus user biasa
def require_user(current_user: dict = Depends(require_auth)) -> dict:
    if current_user.get("role") != "user":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Akses ditolak: Endpoint ini khusus untuk User!",
        )
    return current_user
