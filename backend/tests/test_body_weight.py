"""Tests for /api/body-weight endpoints."""

from tests.conftest import auth_header, login_user, register_user


class TestBodyWeight:
    def test_requires_authentication(self, client):
        assert client.get("/api/body-weight").status_code == 401
        assert client.post("/api/body-weight", json={}).status_code == 401
        assert client.put("/api/body-weight/1", json={}).status_code == 401
        assert client.delete("/api/body-weight/1").status_code == 401

    def test_empty_history_and_summary(self, client):
        register_user(client, email="bw_empty@example.com", username="bw_empty")
        headers = auth_header(login_user(client, email="bw_empty@example.com"))

        resp = client.get("/api/body-weight", headers=headers)
        assert resp.status_code == 200
        data = resp.get_json()["data"]
        assert data["records"] == []
        assert data["summary"] == {
            "count": 0,
            "latest_weight_kg": None,
            "previous_weight_kg": None,
            "change_from_previous_kg": None,
            "total_change_kg": None,
        }

    def test_create_validation_rejects_invalid_weight_and_date(self, client):
        register_user(client, email="bw_val@example.com", username="bw_val")
        headers = auth_header(login_user(client, email="bw_val@example.com"))

        for bad_weight in (0, -5, 10, 501, "abc", None):
            resp = client.post(
                "/api/body-weight",
                headers=headers,
                json={"weight_kg": bad_weight, "recorded_date": "2026-12-20"},
            )
            assert resp.status_code == 400

        for bad_date in ("2026-13-45", "2026-02-30", "20261226", "2026-W52-6", "not-a-date", "", None):
            resp = client.post(
                "/api/body-weight",
                headers=headers,
                json={"weight_kg": 72.5, "recorded_date": bad_date},
            )
            assert resp.status_code == 400

    def test_create_upsert_order_and_summary(self, client):
        register_user(client, email="bw_sum@example.com", username="bw_sum")
        headers = auth_header(login_user(client, email="bw_sum@example.com"))

        r1 = client.post(
            "/api/body-weight",
            headers=headers,
            json={"weight_kg": 75.0, "recorded_date": "2026-12-01", "note": "Start"},
        )
        assert r1.status_code == 201

        r2 = client.post(
            "/api/body-weight",
            headers=headers,
            json={"weight_kg": 74.25, "recorded_date": "2026-12-10"},
        )
        assert r2.status_code == 201

        r3 = client.post(
            "/api/body-weight",
            headers=headers,
            json={"weight_kg": 73.5, "recorded_date": "2026-12-20"},
        )
        assert r3.status_code == 201

        # Duplicate date returns 409 Conflict
        dup = client.post(
            "/api/body-weight",
            headers=headers,
            json={"weight_kg": 73.75, "recorded_date": "2026-12-20", "note": "Corrected"},
        )
        assert dup.status_code == 409

        list_resp = client.get("/api/body-weight", headers=headers)
        assert list_resp.status_code == 200
        data = list_resp.get_json()["data"]
        assert [r["recorded_date"] for r in data["records"]] == [
            "2026-12-20",
            "2026-12-10",
            "2026-12-01",
        ]
        assert data["summary"] == {
            "count": 3,
            "latest_weight_kg": 73.5,
            "previous_weight_kg": 74.25,
            "change_from_previous_kg": -0.75,
            "total_change_kg": -1.5,
        }

    def test_ownership_isolation_update_and_delete(self, client):
        register_user(client, email="bw_o1@example.com", username="bw_owner1")
        owner_headers = auth_header(login_user(client, email="bw_o1@example.com"))

        created = client.post(
            "/api/body-weight",
            headers=owner_headers,
            json={"weight_kg": 70.0, "recorded_date": "2026-12-15"},
        ).get_json()["data"]
        record_id = created["id"]

        register_user(client, email="bw_o2@example.com", username="bw_owner2")
        other_headers = auth_header(login_user(client, email="bw_o2@example.com"))

        assert client.get("/api/body-weight", headers=other_headers).get_json()["data"]["records"] == []
        assert client.put(f"/api/body-weight/{record_id}", headers=other_headers, json={"weight_kg": 68.0}).status_code == 404
        assert client.delete(f"/api/body-weight/{record_id}", headers=other_headers).status_code == 404

        upd = client.put(
            f"/api/body-weight/{record_id}",
            headers=owner_headers,
            json={"weight_kg": 69.5, "note": "Updated"},
        )
        assert upd.status_code == 200
        assert upd.get_json()["data"]["weight_kg"] == 69.5

        dele = client.delete(f"/api/body-weight/{record_id}", headers=owner_headers)
        assert dele.status_code == 200
        assert client.get("/api/body-weight", headers=owner_headers).get_json()["data"]["records"] == []
