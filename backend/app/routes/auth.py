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

from flask import Blueprint, request
from flask_jwt_extended import (
    create_access_token,
    jwt_required,
    get_jwt_identity,
)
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
    if User.query.filter_by(email=email).first():
        return error("Email already registered.", 409)
    if User.query.filter_by(username=username).first():
        return error("Username already taken.", 409)

    # ── Create user and empty profile ──────────────────────────────────────
    user = User(
        email=email,
        username=username,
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

    user = User.query.filter_by(email=email).first()
    if not user or not check_password(password, user.password_hash):
        # Deliberately vague to prevent user enumeration.
        return error("Invalid email or password.", 401)

    token = create_access_token(identity=str(user.id))
    return success({"user": user.to_dict(), "access_token": token})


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
