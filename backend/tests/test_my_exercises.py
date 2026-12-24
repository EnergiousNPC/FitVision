"""Tests for private user-owned custom exercise endpoints."""


def _register_and_login(client, username: str, email: str) -> str:
    reg_res = client.post(
        "/api/auth/register",
        json={
            "username": username,
            "email": email,
            "password": "Password123!",
        },
    )
    assert reg_res.status_code == 201
    return reg_res.get_json()["data"]["access_token"]


class TestMyExercises:
    def test_requires_authentication(self, client):
        assert client.get("/api/my-exercises").status_code == 401
        assert client.post("/api/my-exercises", json={}).status_code == 401
        assert client.get("/api/my-exercises/1").status_code == 401
        assert client.put("/api/my-exercises/1", json={}).status_code == 401
        assert client.delete("/api/my-exercises/1").status_code == 401

    def test_create_list_update_delete_owned_exercise(self, client):
        token = _register_and_login(client, "owner1", "owner1@fitvision.test")
        headers = {"Authorization": f"Bearer {token}"}

        # Create (even if user_id is spoofed in body, owner is derived from JWT)
        create_res = client.post(
            "/api/my-exercises",
            headers=headers,
            json={
                "user_id": 9999,
                "name": "Cable Lateral Raise",
                "muscle_group": "Shoulders",
                "equipment": "Cable Machine",
                "description": "Controlled side raise",
                "instructions": "Stand tall, raise arm to shoulder height",
                "video_url": "https://www.youtube.com/watch?v=dQw4w9WgXcQ",
            },
        )
        assert create_res.status_code == 201
        created = create_res.get_json()["data"]
        assert created["name"] == "Cable Lateral Raise"
        assert created["muscle_group"] == "shoulders"
        assert created["user_id"] != 9999
        ex_id = created["id"]

        # List returns only user's custom exercises
        list_res = client.get("/api/my-exercises", headers=headers)
        assert list_res.status_code == 200
        assert len(list_res.get_json()["data"]) == 1

        # Not exposed in public exercise catalogue
        public_res = client.get("/api/exercises", headers=headers)
        assert public_res.status_code == 200
        public_names = [e["name"] for e in public_res.get_json()["data"]]
        assert "Cable Lateral Raise" not in public_names

        # Get by ID
        get_res = client.get(f"/api/my-exercises/{ex_id}", headers=headers)
        assert get_res.status_code == 200
        assert get_res.get_json()["data"]["id"] == ex_id

        # Update
        put_res = client.put(
            f"/api/my-exercises/{ex_id}",
            headers=headers,
            json={"name": "Single-Arm Cable Lateral Raise"},
        )
        assert put_res.status_code == 200
        assert put_res.get_json()["data"]["name"] == "Single-Arm Cable Lateral Raise"

        # Delete
        del_res = client.delete(f"/api/my-exercises/{ex_id}", headers=headers)
        assert del_res.status_code == 200
        assert del_res.get_json()["data"]["deleted"] is True

        # Confirm deleted
        assert client.get(f"/api/my-exercises/{ex_id}", headers=headers).status_code == 404

    def test_validation_rejects_invalid_name_or_video_url(self, client):
        token = _register_and_login(client, "valuser", "valuser@fitvision.test")
        headers = {"Authorization": f"Bearer {token}"}

        bad_name = client.post(
            "/api/my-exercises",
            headers=headers,
            json={"name": "   ", "muscle_group": "chest"},
        )
        assert bad_name.status_code == 400

        bad_url = client.post(
            "/api/my-exercises",
            headers=headers,
            json={
                "name": "Incline Press",
                "muscle_group": "chest",
                "video_url": "not-a-valid-url",
            },
        )
        assert bad_url.status_code == 400

    def test_cross_user_ownership_isolation(self, client):
        token_a = _register_and_login(client, "usera", "usera@fitvision.test")
        token_b = _register_and_login(client, "userb", "userb@fitvision.test")
        headers_a = {"Authorization": f"Bearer {token_a}"}
        headers_b = {"Authorization": f"Bearer {token_b}"}

        create_res = client.post(
            "/api/my-exercises",
            headers=headers_a,
            json={"name": "Secret A Exercise", "muscle_group": "back"},
        )
        assert create_res.status_code == 201
        ex_id = create_res.get_json()["data"]["id"]

        # User B's list must be empty
        list_b = client.get("/api/my-exercises", headers=headers_b)
        assert list_b.status_code == 200
        assert list_b.get_json()["data"] == []

        # User B cannot read, update, or delete User A's exercise
        assert client.get(f"/api/my-exercises/{ex_id}", headers=headers_b).status_code == 404
        assert (
            client.put(
                f"/api/my-exercises/{ex_id}",
                headers=headers_b,
                json={"name": "Hijacked"},
            ).status_code
            == 404
        )
        assert client.delete(f"/api/my-exercises/{ex_id}", headers=headers_b).status_code == 404

        # User A's exercise remains intact
        get_a = client.get(f"/api/my-exercises/{ex_id}", headers=headers_a)
        assert get_a.status_code == 200
        assert get_a.get_json()["data"]["name"] == "Secret A Exercise"

    def test_non_object_json_bodies_return_400(self, client):
        token = _register_and_login(client, "jsonuser", "jsonuser@fitvision.test")
        headers = {"Authorization": f"Bearer {token}"}

        create_res = client.post(
            "/api/my-exercises",
            headers=headers,
            json={"name": "Valid Exercise", "muscle_group": "core"},
        )
        assert create_res.status_code == 201
        ex_id = create_res.get_json()["data"]["id"]

        for payload in (["Push-Up"], "Push-Up", 123, True):
            post_res = client.post("/api/my-exercises", headers=headers, json=payload)
            assert post_res.status_code == 400
            assert post_res.get_json()["success"] is False

            put_res = client.put(
                f"/api/my-exercises/{ex_id}", headers=headers, json=payload
            )
            assert put_res.status_code == 400
            assert put_res.get_json()["success"] is False
