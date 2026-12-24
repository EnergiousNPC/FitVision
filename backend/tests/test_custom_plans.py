"""Tests for user-created custom workout plan endpoints."""

from app.extensions import db
from app.models.custom_workout_plan import CUSTOM_PLAN_MAX_DAYS
from app.models.exercise import Exercise


def _register_and_login(client, username: str, email: str) -> str:
    res = client.post(
        "/api/auth/register",
        json={
            "username": username,
            "email": email,
            "password": "Password123!",
        },
    )
    assert res.status_code == 201
    return res.get_json()["data"]["access_token"]


def _seed_public_exercise(app, name: str = "Bench Press") -> int:
    with app.app_context():
        ex = Exercise(
            name=name,
            muscle_group="chest",
            difficulty="beginner",
        )
        db.session.add(ex)
        db.session.commit()
        return ex.id


def _create_custom_exercise(client, headers: dict, name: str = "Cable Fly") -> int:
    res = client.post(
        "/api/my-exercises",
        headers=headers,
        json={"name": name, "muscle_group": "chest"},
    )
    assert res.status_code == 201
    return res.get_json()["data"]["id"]


class TestCustomPlans:
    def test_requires_authentication(self, client):
        assert client.get("/api/custom-plans").status_code == 401
        assert client.post("/api/custom-plans", json={}).status_code == 401
        assert client.get("/api/custom-plans/1").status_code == 401
        assert client.put("/api/custom-plans/1", json={}).status_code == 401
        assert client.delete("/api/custom-plans/1").status_code == 401

    def test_create_list_get_update_delete_custom_plan(self, app, client):
        token = _register_and_login(client, "planowner", "planowner@fitvision.test")
        headers = {"Authorization": f"Bearer {token}"}
        pub_id = _seed_public_exercise(app, "Push-Up")
        cust_id = _create_custom_exercise(client, headers, "My Cable Fly")

        # Create
        create_res = client.post(
            "/api/custom-plans",
            headers=headers,
            json={
                "title": "My Push Pull Split",
                "days": [
                    {
                        "focus": "Push",
                        "exercises": [
                            {
                                "source": "public",
                                "exercise_id": pub_id,
                                "sets": 4,
                                "reps": 10,
                                "rest_seconds": 90,
                            },
                            {
                                "source": "custom",
                                "exercise_id": cust_id,
                                "sets": 3,
                                "reps": 12,
                                "rest_seconds": 60,
                            },
                        ],
                    }
                ],
            },
        )
        assert create_res.status_code == 201
        created = create_res.get_json()["data"]
        assert created["title"] == "My Push Pull Split"
        assert len(created["days"]) == 1
        assert created["days"][0]["day_number"] == 1
        assert created["days"][0]["exercises"][0]["exercise_order"] == 1
        assert created["days"][0]["exercises"][1]["exercise_order"] == 2
        plan_id = created["id"]

        # List
        list_res = client.get("/api/custom-plans", headers=headers)
        assert list_res.status_code == 200
        items = list_res.get_json()["data"]
        assert len(items) == 1
        assert items[0]["day_count"] == 1

        # Get detail
        get_res = client.get(f"/api/custom-plans/{plan_id}", headers=headers)
        assert get_res.status_code == 200
        detail = get_res.get_json()["data"]
        assert detail["days"][0]["exercises"][0]["exercise"]["name"] == "Push-Up"
        assert detail["days"][0]["exercises"][1]["exercise"]["name"] == "My Cable Fly"

        # Update
        put_res = client.put(
            f"/api/custom-plans/{plan_id}",
            headers=headers,
            json={
                "title": "Updated Split",
                "days": [
                    {
                        "focus": "Upper",
                        "exercises": [
                            {"source": "public", "exercise_id": pub_id},
                        ],
                    },
                    {
                        "focus": "Chest Isolation",
                        "exercises": [
                            {
                                "source": "custom",
                                "exercise_id": cust_id,
                                "sets": 5,
                                "reps": 8,
                                "rest_seconds": 120,
                            },
                        ],
                    },
                ],
            },
        )
        assert put_res.status_code == 200
        updated = put_res.get_json()["data"]
        assert updated["title"] == "Updated Split"
        assert len(updated["days"]) == 2
        assert updated["days"][1]["day_number"] == 2

        # Delete
        del_res = client.delete(f"/api/custom-plans/{plan_id}", headers=headers)
        assert del_res.status_code == 200
        assert del_res.get_json()["data"]["deleted"] is True
        assert client.get(f"/api/custom-plans/{plan_id}", headers=headers).status_code == 404

    def test_cross_user_plan_and_custom_exercise_isolation(self, app, client):
        token_a = _register_and_login(client, "pusera", "pusera@fitvision.test")
        token_b = _register_and_login(client, "puserb", "puserb@fitvision.test")
        headers_a = {"Authorization": f"Bearer {token_a}"}
        headers_b = {"Authorization": f"Bearer {token_b}"}

        pub_id = _seed_public_exercise(app, "Squat")
        cust_a_id = _create_custom_exercise(client, headers_a, "Secret A Lift")

        # User A creates a plan
        res_a = client.post(
            "/api/custom-plans",
            headers=headers_a,
            json={
                "title": "Plan A",
                "days": [
                    {
                        "focus": "Legs",
                        "exercises": [{"source": "public", "exercise_id": pub_id}],
                    }
                ],
            },
        )
        assert res_a.status_code == 201
        plan_a_id = res_a.get_json()["data"]["id"]

        # User B cannot list, read, update, or delete User A's plan
        assert client.get("/api/custom-plans", headers=headers_b).get_json()["data"] == []
        assert client.get(f"/api/custom-plans/{plan_a_id}", headers=headers_b).status_code == 404
        assert (
            client.put(
                f"/api/custom-plans/{plan_a_id}",
                headers=headers_b,
                json={
                    "title": "Hijacked",
                    "days": [
                        {
                            "exercises": [
                                {"source": "public", "exercise_id": pub_id}
                            ]
                        }
                    ],
                },
            ).status_code
            == 404
        )
        assert client.delete(f"/api/custom-plans/{plan_a_id}", headers=headers_b).status_code == 404

        # User B cannot attach User A's private exercise
        attach_res = client.post(
            "/api/custom-plans",
            headers=headers_b,
            json={
                "title": "Sneaky Plan",
                "days": [
                    {
                        "exercises": [
                            {"source": "custom", "exercise_id": cust_a_id}
                        ]
                    }
                ],
            },
        )
        assert attach_res.status_code == 400
        assert "Secret A Lift" not in attach_res.get_json()["error"]

    def test_validation_and_atomic_update_rollback(self, app, client):
        token = _register_and_login(client, "valplan", "valplan@fitvision.test")
        headers = {"Authorization": f"Bearer {token}"}
        pub_id = _seed_public_exercise(app, "Deadlift")

        # Non-object JSON
        for payload in (["Plan"], "Plan", 123, True):
            res = client.post("/api/custom-plans", headers=headers, json=payload)
            assert res.status_code == 400

        # Empty days
        assert (
            client.post(
                "/api/custom-plans",
                headers=headers,
                json={"title": "Empty", "days": []},
            ).status_code
            == 400
        )

        # Exceeds max days
        too_many_days = [
            {"exercises": [{"source": "public", "exercise_id": pub_id}]}
            for _ in range(CUSTOM_PLAN_MAX_DAYS + 1)
        ]
        assert (
            client.post(
                "/api/custom-plans",
                headers=headers,
                json={"title": "Too Long", "days": too_many_days},
            ).status_code
            == 400
        )

        # Invalid source, exercise_id, sets, reps, rest_seconds, bools
        bad_payloads = [
            {"source": "unknown", "exercise_id": pub_id},
            {"source": "public", "exercise_id": 999999},
            {"source": "public", "exercise_id": pub_id, "sets": 0},
            {"source": "public", "exercise_id": pub_id, "reps": 0},
            {"source": "public", "exercise_id": pub_id, "rest_seconds": -1},
            {"source": "public", "exercise_id": pub_id, "sets": True},
        ]
        for bad_ex in bad_payloads:
            res = client.post(
                "/api/custom-plans",
                headers=headers,
                json={"title": "Bad", "days": [{"exercises": [bad_ex]}]},
            )
            assert res.status_code == 400

        # Create valid plan, then attempt invalid PUT -> must roll back & preserve original
        create_res = client.post(
            "/api/custom-plans",
            headers=headers,
            json={
                "title": "Original Title",
                "days": [
                    {
                        "focus": "Day One",
                        "exercises": [{"source": "public", "exercise_id": pub_id}],
                    }
                ],
            },
        )
        assert create_res.status_code == 201
        plan_id = create_res.get_json()["data"]["id"]

        bad_put = client.put(
            f"/api/custom-plans/{plan_id}",
            headers=headers,
            json={
                "title": "Should Roll Back",
                "days": [
                    {
                        "focus": "Valid Day",
                        "exercises": [{"source": "public", "exercise_id": pub_id}],
                    },
                    {
                        "focus": "Invalid Day",
                        "exercises": [{"source": "public", "exercise_id": 999999}],
                    },
                ],
            },
        )
        assert bad_put.status_code == 400

        preserved = client.get(f"/api/custom-plans/{plan_id}", headers=headers).get_json()["data"]
        assert preserved["title"] == "Original Title"
        assert len(preserved["days"]) == 1

    def test_referenced_custom_exercise_cannot_be_deleted_directly(self, client):
        token = _register_and_login(client, "fkuser", "fkuser@fitvision.test")
        headers = {"Authorization": f"Bearer {token}"}
        cust_id = _create_custom_exercise(client, headers, "Protected Exercise")

        create_res = client.post(
            "/api/custom-plans",
            headers=headers,
            json={
                "title": "FK Plan",
                "days": [
                    {"exercises": [{"source": "custom", "exercise_id": cust_id}]}
                ],
            },
        )
        assert create_res.status_code == 201

        del_res = client.delete(f"/api/my-exercises/{cust_id}", headers=headers)
        assert del_res.status_code == 409
        assert del_res.get_json()["success"] is False
