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


class TestGoogleAuth:

    def test_first_time_google_creates_account_and_profile(self, client, monkeypatch):
        """First-time Google login creates a separate google User and FitnessProfile."""
        from app.models.fitness_profile import FitnessProfile
        from app.models.user import User

        monkeypatch.setattr(
            "app.routes.auth.google_id_token.verify_oauth2_token",
            lambda token, req, aud: {
                "iss": "https://accounts.google.com",
                "sub": "google-sub-123",
                "email": "athlete@example.com",
                "email_verified": True,
                "name": "Athlete One",
            },
        )

        resp = client.post("/api/auth/google", json={"id_token": "valid-token"})
        assert resp.status_code == 201
        data = resp.get_json()["data"]
        assert "access_token" in data
        assert data["user"]["email"] == "athlete@example.com"

        user = User.query.filter_by(
            auth_provider="google", google_sub="google-sub-123"
        ).first()
        assert user is not None
        assert user.password_hash is None
        assert FitnessProfile.query.filter_by(user_id=user.id).first() is not None

    def test_returning_google_user_logs_in(self, client, monkeypatch):
        """Returning Google user logs in with 200 and reuses the same Google User."""
        monkeypatch.setattr(
            "app.routes.auth.google_id_token.verify_oauth2_token",
            lambda token, req, aud: {
                "iss": "accounts.google.com",
                "sub": "google-sub-456",
                "email": "returning@example.com",
                "email_verified": True,
                "name": "Returning User",
            },
        )

        resp1 = client.post("/api/auth/google", json={"id_token": "valid-token"})
        assert resp1.status_code == 201
        user_id_1 = resp1.get_json()["data"]["user"]["id"]

        resp2 = client.post("/api/auth/google", json={"id_token": "valid-token"})
        assert resp2.status_code == 200
        user_id_2 = resp2.get_json()["data"]["user"]["id"]
        assert user_id_1 == user_id_2

    def test_same_email_creates_separate_local_and_google_accounts(
        self, client, monkeypatch
    ):
        """Same email for local and Google must create two independent Users & profiles."""
        from app.models.fitness_profile import FitnessProfile
        from app.models.user import User

        reg = register_user(
            client, email="shared@example.com", username="local_shared"
        )
        assert reg.status_code == 201
        local_id = reg.get_json()["data"]["user"]["id"]

        monkeypatch.setattr(
            "app.routes.auth.google_id_token.verify_oauth2_token",
            lambda token, req, aud: {
                "iss": "https://accounts.google.com",
                "sub": "google-sub-shared",
                "email": "shared@example.com",
                "email_verified": True,
                "name": "Shared User",
            },
        )

        g_resp = client.post("/api/auth/google", json={"id_token": "valid-token"})
        assert g_resp.status_code == 201
        google_id = g_resp.get_json()["data"]["user"]["id"]

        assert local_id != google_id
        assert User.query.filter_by(email="shared@example.com").count() == 2
        assert FitnessProfile.query.filter_by(user_id=local_id).count() == 1
        assert FitnessProfile.query.filter_by(user_id=google_id).count() == 1

    def test_invalid_or_expired_google_token_returns_401(self, client, monkeypatch):
        """Invalid, expired, or wrong-audience tokens return 401."""
        def _raise(*args, **kwargs):
            raise ValueError("Token expired or wrong audience")

        monkeypatch.setattr(
            "app.routes.auth.google_id_token.verify_oauth2_token", _raise
        )

        resp = client.post("/api/auth/google", json={"id_token": "bad-token"})
        assert resp.status_code == 401

    def test_unverified_email_returns_401(self, client, monkeypatch):
        """Unverified Google email returns 401."""
        monkeypatch.setattr(
            "app.routes.auth.google_id_token.verify_oauth2_token",
            lambda token, req, aud: {
                "iss": "https://accounts.google.com",
                "sub": "google-sub-unverified",
                "email": "unverified@example.com",
                "email_verified": False,
            },
        )

        resp = client.post("/api/auth/google", json={"id_token": "valid-token"})
        assert resp.status_code == 401

    def test_missing_id_token_returns_400(self, client):
        """Missing id_token returns 400."""
        resp = client.post("/api/auth/google", json={})
        assert resp.status_code == 400
