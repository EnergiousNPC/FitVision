"""
config.py — Flask configuration classes.

Three environments are provided:
  - DevelopmentConfig  (default): debug on, local MySQL.
  - TestingConfig      : in-memory SQLite so tests need no DB server.
  - ProductionConfig   : debug off, reads DATABASE_URL from environment.

The app factory (app/__init__.py) selects the class via FLASK_ENV.
"""

import os
from dotenv import load_dotenv

# Load .env file so variables are available when config is imported.
load_dotenv()


class BaseConfig:
    """Settings shared across all environments."""
    SECRET_KEY = os.environ.get("SECRET_KEY", "dev-fallback-secret")
    JWT_SECRET_KEY = os.environ.get("JWT_SECRET_KEY", "dev-jwt-fallback")
    SQLALCHEMY_TRACK_MODIFICATIONS = False  # Avoids a deprecation warning
    MAX_CONTENT_LENGTH = int(os.environ.get("MAX_CONTENT_LENGTH", 5 * 1024 * 1024))
    UPLOAD_FOLDER = os.environ.get("UPLOAD_FOLDER", "uploads")
    GOOGLE_CLIENT_ID = os.environ.get("GOOGLE_CLIENT_ID", "")


class DevelopmentConfig(BaseConfig):
    DEBUG = True
    SQLALCHEMY_DATABASE_URI = os.environ.get(
        "DATABASE_URL",
        "mysql+pymysql://root:password@localhost/fitvision_db"
    )


class TestingConfig(BaseConfig):
    """
    Uses SQLite in-memory database so tests run without a MySQL server.
    TESTING=True makes Flask propagate exceptions instead of returning 500.
    """
    TESTING = True
    DEBUG = True
    SQLALCHEMY_DATABASE_URI = "sqlite:///:memory:"
    JWT_SECRET_KEY = "test-jwt-secret"
    GOOGLE_CLIENT_ID = "test-google-client-id.apps.googleusercontent.com"


class ProductionConfig(BaseConfig):
    DEBUG = False
    SQLALCHEMY_DATABASE_URI = os.environ.get("DATABASE_URL")


# Map FLASK_ENV string → config class
config_map = {
    "development": DevelopmentConfig,
    "testing": TestingConfig,
    "production": ProductionConfig,
}
