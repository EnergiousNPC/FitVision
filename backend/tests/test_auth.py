"""
tests/test_auth.py — Tests for the authentication endpoints.

Covers:
  - Registration (happy path, missing fields, duplicate email/username, short password)
  - Login (happy path, wrong password, unknown email)
  - GET /api/auth/me (valid token, missing token)
  - DELETE /api/account
"""

import pytest
from .conftest import register_user, login_user, auth_header


class TestRegister:

    def test_register_success(self, client):
        """A new user can register with valid credentials."""
        resp = register_user(client)
        assert resp.status_code == 201
        data = resp.get_json()
        assert data["success"] is True
        assert "access_token" in data["data"]
        assert data["data"]["user"]["email"] == "test@example.com"
        # Password must NEVER appear in the response.
        assert "password" not in str(data)

    def test_register_missing_fields(self, client):
        """Registration with missing required fields returns 400."""
        resp = client.post("/api/auth/register", json={"email": "x@x.com"})
        assert resp.status_code == 400
        assert resp.get_json()["success"] is False

    def test_register_short_password(self, client):
        """Passwords shorter than 8 characters are rejected."""
        resp = client.post("/api/auth/register", json={
            "email": "a@b.com", "username": "abcde", "password": "123"
        })
        assert resp.status_code == 400

    def test_register_duplicate_email(self, client):
        """Duplicate email registration returns 409 Conflict."""
        register_user(client)
        resp = register_user(client, username="other")
        assert resp.status_code == 409

    def test_register_duplicate_username(self, client):
        """Duplicate username registration returns 409 Conflict."""
        register_user(client)
        resp = register_user(client, email="other@example.com")
        assert resp.status_code == 409


class TestLogin:

    def setup_method(self):
        """Each login test registers a user first."""

    def test_login_success(self, client):
        """Valid credentials return a JWT token."""
        register_user(client)
        resp = client.post("/api/auth/login", json={
            "email": "test@example.com", "password": "password123"
        })
        assert resp.status_code == 200
        assert "access_token" in resp.get_json()["data"]

    def test_login_wrong_password(self, client):
        """Wrong password returns 401."""
        register_user(client)
        resp = client.post("/api/auth/login", json={
            "email": "test@example.com", "password": "wrongpass"
        })
        assert resp.status_code == 401

    def test_login_unknown_email(self, client):
        """Unknown email returns 401 (not 404, to prevent enumeration)."""
        resp = client.post("/api/auth/login", json={
            "email": "nobody@example.com", "password": "password123"
        })
        assert resp.status_code == 401


class TestMe:

    def test_me_authenticated(self, client):
        """GET /me returns user info for a valid token."""
        register_user(client)
        token = login_user(client)
        resp = client.get("/api/auth/me", headers=auth_header(token))
        assert resp.status_code == 200
        assert resp.get_json()["data"]["username"] == "testuser"

    def test_me_no_token(self, client):
        """GET /me without a token returns 401."""
        resp = client.get("/api/auth/me")
        assert resp.status_code == 401


class TestDeleteAccount:

    def test_delete_account(self, client):
        """DELETE /account removes the user and returns 200."""
        register_user(client)
        token = login_user(client)
        resp = client.delete("/api/auth/account", headers=auth_header(token))
        assert resp.status_code == 200
        # Token is now invalid — subsequent /me should fail.
        resp2 = client.get("/api/auth/me", headers=auth_header(token))
        # The user row is gone so it should return 404.
        assert resp2.status_code == 404
