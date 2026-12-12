"""
tests/test_profile.py — Tests for the profile endpoint.

Covers:
  - GET /api/profile (authenticated, unauthenticated)
  - PUT /api/profile (valid update, invalid values)
  - PUT /api/profile/equipment
"""

from .conftest import register_user, login_user, auth_header
from app.models.equipment import Equipment
from app.extensions import db as _db


def _seed_equipment(app):
    """Insert one equipment row so profile/equipment tests work."""
    with app.app_context():
        eq = Equipment(name="Dumbbell", description="Test dumbbell")
        _db.session.add(eq)
        _db.session.commit()
        return eq.id


class TestGetProfile:

    def test_get_profile_authenticated(self, client):
        """Authenticated user can retrieve their profile."""
        register_user(client)
        token = login_user(client)
        resp = client.get("/api/profile", headers=auth_header(token))
        assert resp.status_code == 200
        data = resp.get_json()["data"]
        assert "goal" in data
        assert "equipment" in data
        assert data["session_duration_minutes"] == 45

    def test_get_profile_unauthenticated(self, client):
        """No token → 401."""
        resp = client.get("/api/profile")
        assert resp.status_code == 401


class TestUpdateProfile:

    def test_update_profile_valid(self, client):
        """Valid profile update returns updated data."""
        register_user(client)
        token = login_user(client)
        resp = client.put("/api/profile", headers=auth_header(token), json={
            "goal": "build_muscle",
            "experience_level": "intermediate",
            "days_per_week": 4,
            "height_cm": 175.0,
            "weight_kg": 75.0,
            "session_duration_minutes": 60,
        })
        assert resp.status_code == 200
        data = resp.get_json()["data"]
        assert data["goal"] == "build_muscle"
        assert data["experience_level"] == "intermediate"
        assert data["days_per_week"] == 4
        assert data["session_duration_minutes"] == 60

    def test_update_profile_accepts_valid_session_durations(self, client):
        """Each supported session duration can be saved."""
        register_user(client)
        token = login_user(client)

        for duration in (15, 30, 45, 60, 90):
            resp = client.put(
                "/api/profile",
                headers=auth_header(token),
                json={"session_duration_minutes": duration},
            )
            assert resp.status_code == 200
            assert resp.get_json()["data"]["session_duration_minutes"] == duration

    def test_update_profile_rejects_invalid_session_duration(self, client):
        """Unsupported session durations return a clear validation error."""
        register_user(client)
        token = login_user(client)
        resp = client.put(
            "/api/profile",
            headers=auth_header(token),
            json={"session_duration_minutes": 20},
        )

        assert resp.status_code == 400
        assert "session_duration_minutes" in resp.get_json()["error"]
        assert "15, 30, 45, 60, 90" in resp.get_json()["error"]

    def test_update_profile_rejects_non_integer_session_duration(self, client):
        """Session duration must be an integer option, not a string or boolean."""
        register_user(client)
        token = login_user(client)

        for duration in ("45", True, None):
            resp = client.put(
                "/api/profile",
                headers=auth_header(token),
                json={"session_duration_minutes": duration},
            )
            assert resp.status_code == 400

    def test_update_profile_invalid_goal(self, client):
        """An unrecognised goal string returns 400."""
        register_user(client)
        token = login_user(client)
        resp = client.put("/api/profile", headers=auth_header(token), json={
            "goal": "become_immortal"
        })
        assert resp.status_code == 400

    def test_update_profile_invalid_days(self, client):
        """days_per_week outside 1-7 returns 400."""
        register_user(client)
        token = login_user(client)
        resp = client.put("/api/profile", headers=auth_header(token), json={
            "days_per_week": 8
        })
        assert resp.status_code == 400
