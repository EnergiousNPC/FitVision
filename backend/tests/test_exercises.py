"""Tests for /api/exercises endpoints and optional video_url field."""

from app.extensions import db
from app.models.exercise import Exercise
from tests.conftest import auth_header, login_user, register_user


def _auth_headers(client):
    register_user(client)
    token = login_user(client)
    return auth_header(token)


class TestExercisesVideoUrl:

    def test_list_exercises_includes_video_url_null_when_unset(self, client):
        headers = _auth_headers(client)
        ex = Exercise(
            name="Test Push-Up",
            muscle_group="chest",
            difficulty="beginner",
        )
        db.session.add(ex)
        db.session.commit()

        resp = client.get("/api/exercises", headers=headers)
        assert resp.status_code == 200
        items = resp.get_json()["data"]
        assert len(items) == 1
        assert "video_url" in items[0]
        assert items[0]["video_url"] is None

    def test_get_exercise_returns_video_url_when_present(self, client):
        headers = _auth_headers(client)
        url = "https://www.youtube.com/watch?v=dQw4w9WgXcQ"
        ex = Exercise(
            name="Test Squat",
            muscle_group="legs",
            difficulty="beginner",
            video_url=url,
        )
        db.session.add(ex)
        db.session.commit()

        resp = client.get(f"/api/exercises/{ex.id}", headers=headers)
        assert resp.status_code == 200
        data = resp.get_json()["data"]
        assert data["video_url"] == url

    def test_list_exercises_filters_still_work(self, client):
        headers = _auth_headers(client)
        db.session.add_all([
            Exercise(name="Chest Press", muscle_group="chest", difficulty="beginner"),
            Exercise(name="Pull-Up", muscle_group="back", difficulty="intermediate"),
        ])
        db.session.commit()

        resp = client.get("/api/exercises?muscle=chest", headers=headers)
        assert resp.status_code == 200
        items = resp.get_json()["data"]
        assert len(items) == 1
        assert items[0]["name"] == "Chest Press"
