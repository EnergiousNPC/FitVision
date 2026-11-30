"""
extensions.py — Flask extension instances.

All extensions are created here WITHOUT an app object (using the
application-factory pattern). The app/__init__.py binds them to
the app via extension.init_app(app).

This avoids circular imports between models, routes, and the factory.
"""

from flask_sqlalchemy import SQLAlchemy
from flask_migrate import Migrate
from flask_jwt_extended import JWTManager
from flask_cors import CORS
import bcrypt as _bcrypt

# SQLAlchemy ORM instance — imported by every model file.
db = SQLAlchemy()

# Database migration manager (wraps Alembic).
migrate = Migrate()

# JWT authentication manager.
jwt = JWTManager()

# Cross-Origin Resource Sharing — needed so the Expo app can call the API.
cors = CORS()


def hash_password(plain: str) -> str:
    """Return a bcrypt-hashed version of *plain*."""
    return _bcrypt.hashpw(plain.encode(), _bcrypt.gensalt()).decode()


def check_password(plain: str, hashed: str) -> bool:
    """Return True if *plain* matches *hashed*."""
    return _bcrypt.checkpw(plain.encode(), hashed.encode())
