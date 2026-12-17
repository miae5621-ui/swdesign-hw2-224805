from app import app, VERSION


def client():
    return app.test_client()


def test_health_ok_and_version():
    body = client().get("/health").get_json()
    assert body == {"status": "ok", "version": VERSION}


def test_seats_only_available():
    ids = [s["id"] for s in client().get("/seats").get_json()["seats"]]
    assert ids == ["A1", "A3", "B1"]
