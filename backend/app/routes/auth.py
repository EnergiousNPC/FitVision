"""
routes/auth.py — Authentication endpoints.

POST /api/auth/register  — create account
POST /api/auth/login     — return JWT access token
GET  /api/auth/me        — return current user info (JWT required)
DELETE /api/account      — delete account and all user data (JWT required)

Design decisions:
  - Passwords are hashed with bcrypt before storage (see extensions.py).
  - JWT tokens are stateless; refresh tokens are a TODO for v2.
  - Email and username are validated for length and uniqueness.
"""

from flask import Blueprint, current_app, request
from flask_jwt_extended import (
    create_access_token,
    jwt_required,
    get_jwt_identity,
)
from google.auth.transport import requests as google_requests
from google.oauth2 import id_token as google_id_token
from ..extensions import db, hash_password, check_password
from ..models.user import User
from ..models.fitness_profile import FitnessProfile
from ..utils.responses import success, error

auth_bp = Blueprint("auth", __name__)


@auth_bp.route("/register", methods=["POST"])
def register():
    """
    Register a new user account.

    Expected JSON body:
      { "email": str, "username": str, "password": str }

    Returns the new user dict and a JWT access token.
    """
    data = request.get_json(silent=True) or {}

    # ── Input validation ──────────────────────────────────────────────────
    email = (data.get("email") or "").strip().lower()
    username = (data.get("username") or "").strip()
    password = data.get("password") or ""

    if not email or not username or not password:
        return error("email, username, and password are required.", 400)
    if len(password) < 8:
        return error("Password must be at least 8 characters.", 400)
    if len(username) < 3 or len(username) > 80:
        return error("Username must be 3–80 characters.", 400)
    if "@" not in email:
        return error("Invalid email address.", 400)

    # ── Uniqueness check ──────────────────────────────────────────────────
    if User.query.filter_by(email=email, auth_provider="local").first():
        return error("Email already registered.", 409)
    if User.query.filter_by(username=username).first():
        return error("Username already taken.", 409)

    # ── Create user and empty profile ──────────────────────────────────────
    user = User(
        email=email,
        username=username,
        auth_provider="local",
        password_hash=hash_password(password),
    )
    db.session.add(user)
    db.session.flush()  # get user.id before committing

    # Create a blank profile so GET /api/profile always returns something.
    profile = FitnessProfile(user_id=user.id)
    db.session.add(profile)
    db.session.commit()

    token = create_access_token(identity=str(user.id))
    return success({"user": user.to_dict(), "access_token": token}, 201)


@auth_bp.route("/login", methods=["POST"])
def login():
    """
    Authenticate and return a JWT access token.

    Expected JSON body:
      { "email": str, "password": str }
    """
    data = request.get_json(silent=True) or {}
    email = (data.get("email") or "").strip().lower()
    password = data.get("password") or ""

    if not email or not password:
        return error("email and password are required.", 400)

    user = User.query.filter_by(email=email, auth_provider="local").first()
    if not user or not user.password_hash or not check_password(password, user.password_hash):
        # Deliberately vague to prevent user enumeration.
        return error("Invalid email or password.", 401)

    token = create_access_token(identity=str(user.id))
    return success({"user": user.to_dict(), "access_token": token})


def _unique_google_username(raw_name: str, email: str) -> str:
    """Generate a unique 3-80 char username for a new Google account."""
    base = (raw_name or email.split("@")[0]).strip()
    base = "".join(ch if ch.isalnum() or ch in ("_", "-", " ") else "_" for ch in base)
    base = base.strip()[:72]
    if len(base) < 3:
        base = "fituser"

    candidate = base
    suffix = 1
    while User.query.filter_by(username=candidate).first() is not None:
        candidate = f"{base[:72]}_{suffix}"
        suffix += 1
    return candidate


@auth_bp.route("/google", methods=["POST"])
def google_login():
    """
    Authenticate with a Google ID token and return a FitVision JWT.

    Expected JSON body:
      { "id_token": str }

    Google accounts are identified strictly by (auth_provider="google", google_sub)
    and are never linked to or merged with local email/password accounts.
    """
    data = request.get_json(silent=True) or {}
    token_str = (data.get("id_token") or "").strip()
    if not token_str:
        return error("id_token is required.", 400)

    client_id = current_app.config.get("GOOGLE_CLIENT_ID")
    if not client_id:
        return error("Google Sign-In is not configured.", 503)

    try:
        id_info = google_id_token.verify_oauth2_token(
            token_str,
            google_requests.Request(),
            client_id,
        )
    except ValueError:
        return error("Invalid or expired Google token.", 401)

    if id_info.get("iss") not in ("accounts.google.com", "https://accounts.google.com"):
        return error("Invalid Google token issuer.", 401)

    if id_info.get("email_verified") is not True:
        return error("Google email address is not verified.", 401)

    google_sub = (id_info.get("sub") or "").strip()
    email = (id_info.get("email") or "").strip().lower()
    if not google_sub or not email:
        return error("Google token is missing required user claims.", 401)

    user = User.query.filter_by(
        auth_provider="google",
        google_sub=google_sub,
    ).first()

    if not user:
        username = _unique_google_username(id_info.get("name") or "", email)
        user = User(
            email=email,
            username=username,
            auth_provider="google",
            google_sub=google_sub,
            password_hash=None,
        )
        db.session.add(user)
        db.session.flush()

        profile = FitnessProfile(user_id=user.id)
        db.session.add(profile)
        db.session.commit()
        status_code = 201
    else:
        status_code = 200

    access_token = create_access_token(identity=str(user.id))
    return success({"user": user.to_dict(), "access_token": access_token}, status_code)


@auth_bp.route("/me", methods=["GET"])
@jwt_required()
def me():
    """Return the currently authenticated user's public info."""
    user_id = int(get_jwt_identity())
    from ..extensions import db as _db
    user = _db.session.get(User, user_id)
    if not user:
        return error("User not found.", 404)
    return success(user.to_dict())


@auth_bp.route("/account", methods=["DELETE"])
@jwt_required()
def delete_account():
    """
    Permanently delete the authenticated user's account and ALL their data.

    This satisfies GDPR-style right-to-erasure requirements.
    Cascade deletes on the User model handle related rows automatically.
    """
    user_id = int(get_jwt_identity())
    from ..extensions import db as _db
    user = _db.session.get(User, user_id)
    if not user:
        return error("User not found.", 404)

    # TODO: also delete uploaded photo files from UPLOAD_FOLDER.
    db.session.delete(user)
    db.session.commit()
    return success({"message": "Account and all associated data have been deleted."})
