# ==============================================================================
# handlers/__init__.py
# Re-export seluruh fungsi handler (setara dengan src/handlers.rs di esport_api).
# Memungkinkan main.py memanggil langsung: handlers.register_user, handlers.get_films, dll.
# ==============================================================================

from handlers.general import root, health_check
from handlers.auth import register_user, login_user, login_admin
from handlers.films import (
    get_films,
    get_popular_films,
    get_films_with_average_rating,
    get_film_detail,
    create_film,
    update_film,
    delete_film,
    restore_film,
    get_deleted_films,
    delete_film_permanent,
    add_genre_to_film,
)
from handlers.reviews import get_reviews, submit_review, delete_review
from handlers.watchlist import get_my_watchlist, add_to_watchlist, remove_from_watchlist
from handlers.users import (
    get_all_users_activity,
    get_my_activity,
    delete_my_account,
    delete_admin_account,
)

__all__ = [
    "root",
    "health_check",
    "register_user",
    "login_user",
    "login_admin",
    "get_films",
    "get_popular_films",
    "get_films_with_average_rating",
    "get_film_detail",
    "create_film",
    "update_film",
    "delete_film",
    "restore_film",
    "get_deleted_films",
    "delete_film_permanent",
    "add_genre_to_film",
    "get_reviews",
    "submit_review",
    "delete_review",
    "get_my_watchlist",
    "add_to_watchlist",
    "remove_from_watchlist",
    "get_all_users_activity",
    "get_my_activity",
    "delete_my_account",
    "delete_admin_account",
]
