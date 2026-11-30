"""
tests/conftest.py — pytest fixtures shared across all test modules.

The TestingConfig uses SQLite in-memory so no MySQL server is needed.
Each test function gets a fresh database (function-scoped fixture).
"""

import pytest
from app import create_app
from app.extensions import db as _db


@pytest.fixture(scope="session")
def app():
    """Create the Flask app with test configuration."""
    flask_app = create_app("testing")
    flask_app.config["TESTING"] = True
    return flask_app


@pytest.fixture(scope="function")
def client(app):
    """
    Test client with a fresh database per test.

    Creates all tables before the test and drops them after,
    so each test starts with a clean slate.
    """
    with app.app_context():
        _db.create_all()
        yield app.test_client()
        _db.session.remove()
        _db.drop_all()


@pytest.fixture(scope="function")
def db(app):
    """Raw DB session for tests that need direct ORM access."""
    with app.app_context():
        _db.create_all()
        yield _db
        _db.session.remove()
        _db.drop_all()


# ── Helpers ───────────────────────────────────────────────────────────────────

def register_user(client, email="test@example.com", username="testuser", password="password123"):
    """Register a user and return the response JSON."""
    resp = client.post("/api/auth/register", json={
        "email": email,
        "username": username,
        "password": password,
    })
    return resp


def login_user(client, email="test@example.com", password="password123"):
    """Log in and return the JWT access token string."""
    resp = client.post("/api/auth/login", json={
        "email": email,
        "password": password,
    })
    data = resp.get_json()
    return data["data"]["access_token"]


def auth_header(token: str) -> dict:
    """Return the Authorization header dict for a JWT token."""
    return {"Authorization": f"Bearer {token}"}
