# LumaDesk 좌석 예약 API: 릴리스 자동화와 블루그린 배포

| 경로 | 설명 |
|---|---|
| `GET /health` | `{"status": "ok", "version": "0.2.0"}` |
| `GET /seats` | 빈 좌석 목록. v0.2.0 부터 `FEATURE_SEAT_FLOOR=on` 이면 층(`floor`) 정보가 붙는다 |

구성: Flask 앱 + pytest, GitHub Actions(`.github/workflows/release.yml`), ghcr.io, nginx 프록시(컨테이너, host 네트워크).

```
            :8080 seat-proxy (nginx)
                 │  upstream = deploy/nginx/upstream/active.conf
        ┌────────┴────────┐
  :8081 seat-blue      :8082 seat-green
       v0.1.0              v0.2.0
```

## 0. 준비

```bash
python3 -m venv .venv && .venv/bin/pip install -r requirements.txt
.venv/bin/pytest -v
# 이미지 이름: 기본값은 deploy/config.sh 의 IMAGE. 다르면 환경 변수로 넘긴다.
export IMAGE=ghcr.io/miae5621-ui/swdesign-hw2-224805
```

## 1. 릴리스

`v`로 시작하는 태그를 push 하면 `test` 잡이 먼저 돌고, 통과했을 때만 `release` 잡이 이미지를 `ghcr.io/<저장소>:<태그>` 로 올린다.

```bash
git push origin main
git push origin v0.1.0      # 성공 → ghcr.io/...:v0.1.0
git push origin v0.2.0      # 성공 → ghcr.io/...:v0.2.0
git push origin v0.2.1      # 테스트 실패 → release 잡 skipped, 이미지 없음
```

GitHub 없이 같은 순서를 로컬에서 확인할 때: `scripts/ci_local.sh v0.2.1`

## 2. 컨테이너 실행

```bash
docker pull $IMAGE:v0.1.0 && docker pull $IMAGE:v0.2.0   # 레지스트리 사용 시
./deploy/up.sh             # blue(:8081, v0.1.0) + green(:8082, v0.2.0) + proxy(:8080 → blue)
curl localhost:8080/health
```

## 3. 전환 (블루 → 그린)

```bash
./deploy/switch.sh green   # green /health 확인 → 정상일 때만 upstream 교체 + nginx reload
```

실패 응답 수 비교(0.1초 간격 요청, 12초):

```bash
scripts/bench.sh bluegreen   # switch.sh 로 전환
scripts/bench.sh samestop    # 같은 포트 컨테이너를 멈추고 새 판으로 다시 띄움
```

## 4. 되돌리기

```bash
time ./deploy/switch.sh blue
```

## 기능 깃발

이미지는 그대로 두고 컨테이너 환경 변수만 바꾼다.

```bash
docker rm -f seat-green
docker run -d --name seat-green -p 8082:5000 -e FEATURE_SEAT_FLOOR=on  $IMAGE:v0.2.0
curl localhost:8082/seats   # floor 포함
docker rm -f seat-green
docker run -d --name seat-green -p 8082:5000 -e FEATURE_SEAT_FLOOR=off $IMAGE:v0.2.0
curl localhost:8082/seats   # floor 없음
```
