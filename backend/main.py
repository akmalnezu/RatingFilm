# ==============================================================================
# main.py
# Entry point FastAPI (tanpa 'def'): hanya setup server & daftar semua endpoint.
# - 100% endpoint memanggil Stored Procedure (CALL) — ZERO SELECT di API
# - Pembatasan Role (RBAC) via JWT Token:
#   * Public       : tanpa login
#   * Khusus User  : role = 'user'  (user_id otomatis diambil dari JWT Token)
#   * Khusus Admin : role = 'admin' (admin_id otomatis diambil dari JWT Token)
# ==============================================================================

import os
import uvicorn
from fastapi import FastAPI, status
from fastapi.middleware.cors import CORSMiddleware
import handlers

# Inisialisasi aplikasi FastAPI beserta Swagger UI (/docs) dan ReDoc (/redoc)
app = FastAPI(
    title="MBD Film Database API (FastAPI)",
    description="REST API Rating & Review Film — 100% CALL Stored Procedure, JWT Role-Based Access Control (User vs Admin), & Trigger 1-per-child.",
    version="1.0.0",
    docs_url="/docs",
    redoc_url="/redoc",
)

# Mengaktifkan CORS agar API bisa diakses dari browser / frontend
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


# ==============================================================================
# 1. GENERAL — PUBLIC (handlers/general.py)
# ==============================================================================
app.add_api_route("/", handlers.root, methods=["GET"], tags=["General"], summary="Ringkasan API")
app.add_api_route("/health", handlers.health_check, methods=["GET"], tags=["General"], summary="Cek Koneksi Database (CALL HealthCheck)")


# ==============================================================================
# 2. AUTH — PUBLIC (handlers/auth.py)
# ==============================================================================
app.add_api_route("/api/auth/register", handlers.register_user, methods=["POST"], status_code=status.HTTP_201_CREATED, tags=["Auth"], summary="Registrasi User Baru (CALL RegistrasiUser)")
app.add_api_route("/api/auth/login", handlers.login_user, methods=["POST"], status_code=status.HTTP_200_OK, tags=["Auth"], summary="Login User → Dapat JWT Token (role: user)")
app.add_api_route("/api/auth/admin/login", handlers.login_admin, methods=["POST"], status_code=status.HTTP_200_OK, tags=["Auth"], summary="Login Admin → Dapat JWT Token (role: admin)")


# ==============================================================================
# 3. FILMS & GENRE (handlers/films.py)
#    - GET              : Public (CALL GetAllFilms / FilterFilmByGenre / GetPopularFilms / GetFilmDetail)
#    - POST/PUT/DELETE  : KHUSUS ADMIN (User biasa otomatis ditolak 403 Forbidden)
# ==============================================================================
app.add_api_route("/api/films", handlers.get_films, methods=["GET"], tags=["Films (Public)"], summary="Daftar Film / Cari Film (?q=) / Filter Genre (?genre=)")
app.add_api_route("/api/films/popular", handlers.get_popular_films, methods=["GET"], tags=["Films (Public)"], summary="10 Film Terpopuler (CALL GetPopularFilms)")
app.add_api_route("/api/films/summary-ratings", handlers.get_films_with_average_rating, methods=["GET"], tags=["Films (Public)"], summary="Ringkasan Rating Film (CALL GetFilmSummaryRatings)")
app.add_api_route("/api/films/deleted", handlers.get_deleted_films, methods=["GET"], tags=["Films (Admin Only)"], summary="[ADMIN] Daftar Film Terhapus / Soft Delete (CALL GetDeletedFilms)")
app.add_api_route("/api/films/{film_id}", handlers.get_film_detail, methods=["GET"], tags=["Films (Public)"], summary="Detail Film & Ulasan (CALL GetFilmDetail)")

app.add_api_route("/api/films", handlers.create_film, methods=["POST"], status_code=status.HTTP_201_CREATED, tags=["Films (Admin Only)"], summary="[ADMIN] Tambah Film Baru (CALL TambahFilm)")
app.add_api_route("/api/films/{film_id}", handlers.update_film, methods=["PUT"], tags=["Films (Admin Only)"], summary="[ADMIN] Ubah Data Film (CALL UbahFilm)")
app.add_api_route("/api/films/{film_id}", handlers.delete_film, methods=["DELETE"], tags=["Films (Admin Only)"], summary="[ADMIN] Soft Delete Film (CALL HapusFilm)")
app.add_api_route("/api/films/{film_id}/restore", handlers.restore_film, methods=["PUT"], tags=["Films (Admin Only)"], summary="[ADMIN] Restore Film Terhapus (CALL RestoreFilm)")
app.add_api_route("/api/films/{film_id}/permanent", handlers.delete_film_permanent, methods=["DELETE"], tags=["Films (Admin Only)"], summary="[ADMIN] Hard Delete Film Permanen (CALL HapusFilmPermanen)")
app.add_api_route("/api/films/{film_id}/genres", handlers.add_genre_to_film, methods=["POST"], tags=["Films (Admin Only)"], summary="[ADMIN] Tambah Genre ke Film (CALL TambahGenreKeFilm)")


# ==============================================================================
# 4. REVIEWS & RATINGS (handlers/reviews.py)
#    - GET         : Public (CALL GetReviews)
#    - POST/DELETE : KHUSUS USER (user_id otomatis dari JWT Token)
# ==============================================================================
app.add_api_route("/api/reviews", handlers.get_reviews, methods=["GET"], tags=["Reviews & Ratings"], summary="Daftar Ulasan & Rating (CALL GetReviews)")
app.add_api_route("/api/reviews", handlers.submit_review, methods=["POST"], tags=["Reviews & Ratings"], summary="[USER] Beri / Update Ulasan & Rating (CALL BeriUlasan)")
app.add_api_route("/api/reviews", handlers.delete_review, methods=["DELETE"], tags=["Reviews & Ratings"], summary="[USER] Hapus Ulasan & Rating Milik Sendiri (CALL HapusUlasan)")


# ==============================================================================
# 5. WATCHLIST — KHUSUS USER (handlers/watchlist.py)
#    user_id otomatis diambil dari JWT Token User yang sedang login
# ==============================================================================
app.add_api_route("/api/watchlist/me", handlers.get_my_watchlist, methods=["GET"], tags=["Watchlist (User Only)"], summary="[USER] Lihat Daftar Watchlist Milik Sendiri (CALL GetUserWatchlist)")
app.add_api_route("/api/watchlist", handlers.add_to_watchlist, methods=["POST"], status_code=status.HTTP_201_CREATED, tags=["Watchlist (User Only)"], summary="[USER] Tambah Film ke Watchlist (CALL TambahWatchlist)")
app.add_api_route("/api/watchlist", handlers.remove_from_watchlist, methods=["DELETE"], tags=["Watchlist (User Only)"], summary="[USER] Hapus Film dari Watchlist (CALL HapusWatchlist)")


# ==============================================================================
# 6. USERS & ADMIN (handlers/users.py)
#    - /me/*    : KHUSUS USER (user_id otomatis dari JWT Token)
#    - /activity & /admin/{id} : KHUSUS ADMIN
# ==============================================================================
app.add_api_route("/api/users/me/activity", handlers.get_my_activity, methods=["GET"], tags=["Users (User Only)"], summary="[USER] Lihat Aktivitas Milik Sendiri (CALL GetUserActivity)")
app.add_api_route("/api/users/me", handlers.delete_my_account, methods=["DELETE"], tags=["Users (User Only)"], summary="[USER] Hapus Akun Milik Sendiri (CALL HapusAkun)")
app.add_api_route("/api/users/activity", handlers.get_all_users_activity, methods=["GET"], tags=["Users (Admin Only)"], summary="[ADMIN] Lihat Aktivitas Semua User (CALL GetAllUsersActivity)")
app.add_api_route("/api/users/admin/{admin_id}", handlers.delete_admin_account, methods=["DELETE"], tags=["Users (Admin Only)"], summary="[ADMIN] Hapus Akun Admin (CALL HapusAKunAdmin)")


# Menjalankan server uvicorn jika file ini dieksekusi langsung (python main.py)
if __name__ == "__main__":
    port = int(os.getenv("PORT", "8000"))
    uvicorn.run("main:app", host="0.0.0.0", port=port, reload=True)
