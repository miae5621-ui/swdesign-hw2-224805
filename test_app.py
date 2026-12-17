from app import app, VERSION


def client():
    return app.test_client()


def test_health_ok_and_version():
    body = client().get("/health").get_json()
    assert body == {"status": "ok", "version": VERSION}


def test_seats_only_available():
    ids = [s["id"] for s in client().get("/seats").get_json()["seats"]]
    assert ids == ["A1", "A3", "B1"]


def test_floor_flag_off_by_default(monkeypatch):
    monkeypatch.delenv("FEATURE_SEAT_FLOOR", raising=False)
    seats = client().get("/seats").get_json()["seats"]
    assert all("floor" not in s for s in seats)


def test_floor_flag_on(monkeypatch):
    monkeypatch.setenv("FEATURE_SEAT_FLOOR", "on")
    seats = client().get("/seats").get_json()["seats"]
    assert seats[0] == {"id": "A1", "floor": 1}
    assert seats[-1] == {"id": "B1", "floor": 2}
