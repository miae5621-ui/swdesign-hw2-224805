import os
from flask import Flask, jsonify

app = Flask(__name__)
VERSION = "0.2.0"

# 기능 깃발: 이미지를 다시 빌드하지 않고 컨테이너 환경 변수로 켜고 끈다.
def seat_floor_enabled():
    return os.getenv("FEATURE_SEAT_FLOOR", "off").lower() in ("on", "1", "true")

# 스터디카페 좌석 고정 목록 (실제 서비스라면 DB에서 읽는다)
SEATS = [
    {"id": "A1", "floor": 1, "available": True},
    {"id": "A2", "floor": 1, "available": False},
    {"id": "A3", "floor": 1, "available": True},
    {"id": "B1", "floor": 2, "available": True},
    {"id": "B2", "floor": 2, "available": False},
]


@app.get("/health")
def health():
    return jsonify(status="ok", version=VERSION)


@app.get("/seats")
def seats():
    with_floor = seat_floor_enabled()
    free = [
        {"id": s["id"], "floor": s["floor"]} if with_floor else {"id": s["id"]}
        for s in SEATS if s["available"]
    ]
    return jsonify(version=VERSION, seats=free)


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000)
