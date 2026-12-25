"""Tests for GET /api/logs and the include_sets query parameter."""

from app.extensions import db
from app.models.exercise import Exercise
from tests.conftest import auth_header, login_user, register_user


def _seed_exercise() -> int:
    exercise = Exercise(
        name="Barbell Squat",
        muscle_group="legs",
        difficulty="intermediate",
        description="Compound lower-body lift.",
    )
    db.session.add(exercise)
    db.session.commit()
    return exercise.id


def _create_log(client, headers, exercise_id: int, notes: str = "Leg day"):
    resp = client.post(
        "/api/logs",
        headers=headers,
        json={
            "duration_minutes": 45,
            "notes": notes,
            "sets": [
                {
                    "exercise_id": exercise_id,
                    "set_number": 1,
                    "reps_completed": 8,
                    "weight_kg": 80.0,
                },
                {
                    "exercise_id": exercise_id,
                    "set_number": 2,
                    "reps_completed": 8,
                    "weight_kg": 85.0,
                },
            ],
        },
    )
    assert resp.status_code == 201
    return resp.get_json()["data"]


class TestListLogs:
    def test_requires_authentication(self, client):
        assert client.get("/api/logs").status_code == 401
        assert client.get("/api/logs?include_sets=true").status_code == 401

    def test_default_returns_summary_without_sets(self, client):
        register_user(client, email="u1@example.com", username="user1")
        token = login_user(client, email="u1@example.com")
        headers = auth_header(token)
        exercise_id = _seed_exercise()
        _create_log(client, headers, exercise_id)

        resp = client.get("/api/logs", headers=headers)
        assert resp.status_code == 200
        logs = resp.get_json()["data"]
        assert len(logs) == 1
        assert logs[0]["duration_minutes"] == 45
        assert "sets" not in logs[0]

    def test_include_sets_truthy_values_return_sets(self, client):
        register_user(client, email="u2@example.com", username="user2")
        token = login_user(client, email="u2@example.com")
        headers = auth_header(token)
        exercise_id = _seed_exercise()
        _create_log(client, headers, exercise_id)

        for value in ("true", "1", "yes"):
            resp = client.get(f"/api/logs?include_sets={value}", headers=headers)
            assert resp.status_code == 200
            logs = resp.get_json()["data"]
            assert len(logs) == 1
            assert "sets" in logs[0]
            assert len(logs[0]["sets"]) == 2
            assert logs[0]["sets"][0]["weight_kg"] == 80.0
            assert logs[0]["sets"][1]["weight_kg"] == 85.0

    def test_include_sets_falsy_values_return_summary_only(self, client):
        register_user(client, email="u3@example.com", username="user3")
        token = login_user(client, email="u3@example.com")
        headers = auth_header(token)
        exercise_id = _seed_exercise()
        _create_log(client, headers, exercise_id)

        for value in ("false", "0"):
            resp = client.get(f"/api/logs?include_sets={value}", headers=headers)
            assert resp.status_code == 200
            logs = resp.get_json()["data"]
            assert len(logs) == 1
            assert "sets" not in logs[0]

    def test_user_cannot_retrieve_another_users_logs(self, client):
        register_user(client, email="owner@example.com", username="owner")
        owner_token = login_user(client, email="owner@example.com")
        owner_headers = auth_header(owner_token)
        exercise_id = _seed_exercise()
        _create_log(client, owner_headers, exercise_id, notes="Owner workout")

        register_user(client, email="other@example.com", username="other")
        other_token = login_user(client, email="other@example.com")
        other_headers = auth_header(other_token)

        resp = client.get("/api/logs?include_sets=true", headers=other_headers)
        assert resp.status_code == 200
        assert resp.get_json()["data"] == []


class TestGetLogDetail:
    def test_requires_authentication(self, client):
        assert client.get("/api/logs/1").status_code == 401

    def test_owner_can_retrieve_log_detail(self, client):
        register_user(client, email="detail1@example.com", username="detail1")
        token = login_user(client, email="detail1@example.com")
        headers = auth_header(token)
        exercise_id = _seed_exercise()
        created = _create_log(client, headers, exercise_id, notes="Strong session")

        resp = client.get(f"/api/logs/{created['id']}", headers=headers)
        assert resp.status_code == 200
        data = resp.get_json()["data"]
        assert data["id"] == created["id"]
        assert data["notes"] == "Strong session"
        assert len(data["sets"]) == 2
        assert data["sets"][0]["exercise_name"] == "Barbell Squat"
        assert data["sets"][0]["weight_kg"] == 80.0

    def test_other_user_cannot_retrieve_log_detail(self, client):
        register_user(client, email="detail_owner@example.com", username="detail_owner")
        owner_token = login_user(client, email="detail_owner@example.com")
        owner_headers = auth_header(owner_token)
        exercise_id = _seed_exercise()
        created = _create_log(client, owner_headers, exercise_id)

        register_user(client, email="detail_other@example.com", username="detail_other")
        other_token = login_user(client, email="detail_other@example.com")
        other_headers = auth_header(other_token)

        resp = client.get(f"/api/logs/{created['id']}", headers=other_headers)
        assert resp.status_code == 404

    def test_missing_log_returns_404(self, client):
        register_user(client, email="detail_missing@example.com", username="detail_missing")
        token = login_user(client, email="detail_missing@example.com")
        headers = auth_header(token)

        resp = client.get("/api/logs/99999", headers=headers)
        assert resp.status_code == 404


class TestCustomWorkoutLogging:
    def _create_custom_exercise(self, client, headers, name="Cable Fly"):
        resp = client.post(
            "/api/my-exercises",
            headers=headers,
            json={"name": name, "muscle_group": "chest"},
        )
        assert resp.status_code == 201
        return resp.get_json()["data"]["id"]

    def _create_custom_plan_day(self, client, headers, custom_ex_id):
        resp = client.post(
            "/api/custom-plans",
            headers=headers,
            json={
                "title": "PPL Custom",
                "days": [
                    {
                        "day_number": 1,
                        "focus": "Push",
                        "exercises": [
                            {"source": "custom", "exercise_id": custom_ex_id, "sets": 3, "reps": 10}
                        ],
                    }
                ],
            },
        )
        assert resp.status_code == 201
        return resp.get_json()["data"]["days"][0]["id"]

    def test_public_custom_and_mixed_workout_logging_and_detail(self, client):
        register_user(client, email="mix@example.com", username="mixuser")
        token = login_user(client, email="mix@example.com")
        headers = auth_header(token)

        pub_id = _seed_exercise()
        cust_id = self._create_custom_exercise(client, headers, name="Cable Fly")
        day_id = self._create_custom_plan_day(client, headers, cust_id)

        resp = client.post(
            "/api/logs",
            headers=headers,
            json={
                "custom_plan_day_id": day_id,
                "duration_minutes": 40,
                "notes": "Mixed session",
                "sets": [
                    {"exercise_id": pub_id, "set_number": 1, "reps_completed": 8, "weight_kg": 80.0},
                    {"custom_exercise_id": cust_id, "set_number": 1, "reps_completed": 12, "weight_kg": 15.0},
                ],
            },
        )
        assert resp.status_code == 201
        created = resp.get_json()["data"]
        assert created["custom_plan_day_id"] == day_id
        assert len(created["sets"]) == 2
        assert created["sets"][0]["source"] == "public"
        assert created["sets"][0]["exercise_id"] == pub_id
        assert created["sets"][0]["custom_exercise_id"] is None
        assert created["sets"][0]["exercise_name"] == "Barbell Squat"
        assert created["sets"][1]["source"] == "custom"
        assert created["sets"][1]["exercise_id"] is None
        assert created["sets"][1]["custom_exercise_id"] == cust_id
        assert created["sets"][1]["exercise_name"] == "Cable Fly"

        detail_resp = client.get(f"/api/logs/{created['id']}", headers=headers)
        assert detail_resp.status_code == 200
        detail = detail_resp.get_json()["data"]
        assert detail["custom_plan_day_id"] == day_id
        assert detail["sets"][1]["exercise_name"] == "Cable Fly"

    def test_rejects_both_or_neither_exercise_reference(self, client):
        register_user(client, email="xor@example.com", username="xoruser")
        token = login_user(client, email="xor@example.com")
        headers = auth_header(token)
        pub_id = _seed_exercise()
        cust_id = self._create_custom_exercise(client, headers)

        both_resp = client.post(
            "/api/logs",
            headers=headers,
            json={"sets": [{"exercise_id": pub_id, "custom_exercise_id": cust_id, "set_number": 1}]},
        )
        assert both_resp.status_code == 400

        neither_resp = client.post(
            "/api/logs",
            headers=headers,
            json={"sets": [{"set_number": 1, "reps_completed": 10}]},
        )
        assert neither_resp.status_code == 400

    def test_rejects_other_users_custom_exercise_and_plan_day(self, client):
        register_user(client, email="o1@example.com", username="ownerone")
        owner_headers = auth_header(login_user(client, email="o1@example.com"))
        cust_id = self._create_custom_exercise(client, owner_headers)
        day_id = self._create_custom_plan_day(client, owner_headers, cust_id)

        register_user(client, email="o2@example.com", username="ownertwo")
        other_headers = auth_header(login_user(client, email="o2@example.com"))

        ex_resp = client.post(
            "/api/logs",
            headers=other_headers,
            json={"sets": [{"custom_exercise_id": cust_id, "set_number": 1}]},
        )
        assert ex_resp.status_code == 404

        day_resp = client.post(
            "/api/logs",
            headers=other_headers,
            json={"custom_plan_day_id": day_id, "sets": []},
        )
        assert day_resp.status_code == 404

    def test_rejects_both_plan_references_and_resolves_titles(self, client):
        from app.models.user import User
        from app.models.workout_plan import PlanSession, WorkoutPlan

        register_user(client, email="titles@example.com", username="titlesuser")
        headers = auth_header(login_user(client, email="titles@example.com"))
        user = User.query.filter_by(email="titles@example.com").first()

        gen_plan = WorkoutPlan(user_id=user.id, name="Upper Lower", goal="build_muscle")
        db.session.add(gen_plan)
        db.session.flush()
        gen_session = PlanSession(plan_id=gen_plan.id, day_number=1, focus="Upper Body")
        db.session.add(gen_session)
        db.session.commit()

        pub_id = _seed_exercise()
        cust_id = self._create_custom_exercise(client, headers, name="Cable Fly")
        day_id = self._create_custom_plan_day(client, headers, cust_id)

        # Both plan references supplied -> 400
        both_plans = client.post(
            "/api/logs",
            headers=headers,
            json={
                "plan_session_id": gen_session.id,
                "custom_plan_day_id": day_id,
                "sets": [],
            },
        )
        assert both_plans.status_code == 400

        # Generated workout title resolution
        gen_log = client.post(
            "/api/logs",
            headers=headers,
            json={"plan_session_id": gen_session.id, "sets": [{"exercise_id": pub_id, "set_number": 1}]},
        )
        assert gen_log.status_code == 201
        assert gen_log.get_json()["data"]["workout_name"] == "Upper Lower · Upper Body"

        # Custom workout title resolution
        cust_log = client.post(
            "/api/logs",
            headers=headers,
            json={"custom_plan_day_id": day_id, "sets": [{"custom_exercise_id": cust_id, "set_number": 1}]},
        )
        assert cust_log.status_code == 201
        assert cust_log.get_json()["data"]["workout_name"] == "PPL Custom · Push"

        # Ad-hoc workout fallback title
        adhoc_log = client.post(
            "/api/logs",
            headers=headers,
            json={"sets": [{"exercise_id": pub_id, "set_number": 1}]},
        )
        assert adhoc_log.status_code == 201
        assert adhoc_log.get_json()["data"]["workout_name"] == "Workout"

    def test_historical_custom_exercise_cannot_be_deleted(self, client):
        register_user(client, email="del1@example.com", username="delowner")
        owner_headers = auth_header(login_user(client, email="del1@example.com"))
        cust_id = self._create_custom_exercise(client, owner_headers, name="Seated Row")

        log_resp = client.post(
            "/api/logs",
            headers=owner_headers,
            json={"sets": [{"custom_exercise_id": cust_id, "set_number": 1}]},
        )
        assert log_resp.status_code == 201

        del_resp = client.delete(f"/api/my-exercises/{cust_id}", headers=owner_headers)
        assert del_resp.status_code == 409

        register_user(client, email="del2@example.com", username="delother")
        other_headers = auth_header(login_user(client, email="del2@example.com"))
        other_del = client.delete(f"/api/my-exercises/{cust_id}", headers=other_headers)
        assert other_del.status_code == 404
