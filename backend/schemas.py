# ==============================================================================
# schemas.py
# Berisi model Pydantic untuk memvalidasi struktur & tipe data JSON yang dikirim
# oleh client (Swagger UI / frontend) sebelum diproses ke Stored Procedure.
# Catatan: user_id dan admin_id TIDAK perlu dikirim manual di body JSON,
# karena otomatis diambil dari JWT token hasil endpoint Login.
# ==============================================================================

from pydantic import BaseModel, Field

# Format body JSON untuk registrasi user baru (POST /api/auth/register)
class UserRegisterRequest(BaseModel):
    username: str = Field(..., min_length=2, max_length=50, example="Wisnu")
    email: str = Field(..., max_length=100, example="wisnu@example.com")
    password: str = Field(..., min_length=4, max_length=100, example="password123")

# Format body JSON untuk login user (POST /api/auth/login)
class UserLoginRequest(BaseModel):
    akun: str = Field(..., description="Username atau Email", example="ariel@gmail.com")
    password: str = Field(..., example="ariel123")

# Format body JSON untuk login admin (POST /api/auth/admin/login)
class AdminLoginRequest(BaseModel):
    username: str = Field(..., example="admin1")
    password: str = Field(..., example="admin1123")

# Format body JSON untuk tambah film baru oleh admin (POST /api/films)
# admin_id otomatis diambil dari JWT token Admin yang sedang login
class FilmCreateRequest(BaseModel):
    judul: str = Field(..., max_length=100, example="Inception")
    sutradara: str = Field(..., max_length=100, example="Christopher Nolan")
    pemeran: str = Field(..., max_length=100, example="Leonardo DiCaprio")
    tahun_rilis: int = Field(..., example=2010)
    sinopsis: str = Field(..., max_length=100, example="A thief who steals corporate secrets through dream-sharing.")

# Format body JSON untuk ubah data film oleh admin (PUT /api/films/{film_id})
class FilmUpdateRequest(BaseModel):
    judul: str = Field(..., max_length=100, example="Inception (Remastered)")
    sutradara: str = Field(..., max_length=100, example="Christopher Nolan")
    pemeran: str = Field(..., max_length=100, example="Leonardo DiCaprio, Joseph Gordon-Levitt")
    tahun_rilis: int = Field(..., example=2010)
    sinopsis: str = Field(..., max_length=100, example="Dom Cobb is a skilled thief who enters dreams.")

# Format body JSON untuk menambahkan genre ke suatu film (POST /api/films/{film_id}/genres)
class FilmGenreRequest(BaseModel):
    nama_genre: str = Field(..., max_length=50, example="Action")

# Format body JSON untuk memberi / memperbarui rating (1-10) dan review film (POST /api/reviews)
# user_id otomatis diambil dari JWT token User yang sedang login
class ReviewCreateRequest(BaseModel):
    film_id: int = Field(..., example=1)
    nilai: int = Field(..., ge=1, le=10, description="Rating dari 1 hingga 10", example=9)
    isi_review: str = Field(..., max_length=250, example="Film yang sangat luar biasa dan berkesan!")

# Format body JSON untuk menambahkan film ke daftar watchlist user (POST /api/watchlist)
# user_id otomatis diambil dari JWT token User yang sedang login
class WatchlistRequest(BaseModel):
    film_id: int = Field(..., example=1)
