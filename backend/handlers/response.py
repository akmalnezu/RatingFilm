# ==============================================================================
# handlers/response.py
# Helper format respons standar (setara dengan src/handlers/response.rs pada
# struktur referensi) agar format JSON sukses, pesan, dan log error konsisten.
# ==============================================================================

import logging
from typing import Any, Optional
from fastapi.responses import JSONResponse

logger = logging.getLogger("ratingfilm_api")

# Mengembalikan respons JSON berisi pesan sukses standar
def message(status_code: int, text: str, source: Optional[str] = None) -> JSONResponse:
    payload: dict[str, Any] = {"success": True, "message": text}
    if source:
        payload["source"] = source
    return JSONResponse(status_code=status_code, content=payload)

# Mengembalikan respons JSON berisi data hasil query/procedure
def data_response(data: Any, status_code: int = 200, **extra: Any) -> JSONResponse:
    payload: dict[str, Any] = {"success": True, **extra, "data": data}
    return JSONResponse(status_code=status_code, content=payload)

# Mengembalikan respons JSON untuk error dengan status code tertentu
def error_response(status_code: int, text: str) -> JSONResponse:
    return JSONResponse(status_code=status_code, content={"success": False, "error": text})

# Mencatat log error di terminal server untuk memudahkan debugging
def log_error(context: str, error: Any) -> None:
    logger.error("[%s] Request operation failed: %s", context, error)
