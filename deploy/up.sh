#!/usr/bin/env bash
# 블루(v0.1.0)와 그린(v0.2.0)을 다른 포트로 함께 띄우고, nginx 프록시는 블루를 가리키게 한다.
set -euo pipefail
source "$(dirname "$0")/config.sh"
BLUE_TAG="${BLUE_TAG:-v0.1.0}"; GREEN_TAG="${GREEN_TAG:-v0.2.0}"

docker rm -f seat-blue seat-green seat-proxy >/dev/null 2>&1 || true
docker run -d --name seat-blue  -p ${BLUE_PORT}:5000  "$IMAGE:$BLUE_TAG"  >/dev/null
docker run -d --name seat-green -p ${GREEN_PORT}:5000 \
    -e FEATURE_SEAT_FLOOR="${FEATURE_SEAT_FLOOR:-off}" "$IMAGE:$GREEN_TAG" >/dev/null

echo "upstream app { server 127.0.0.1:${BLUE_PORT}; }  # blue" > "$DEPLOY_DIR/nginx/upstream/active.conf"
docker run -d --name seat-proxy --network host \
    -v "$DEPLOY_DIR/nginx/nginx.conf:/etc/nginx/nginx.conf:ro" \
    -v "$DEPLOY_DIR/nginx/upstream:/etc/nginx/upstream:ro" \
    nginx:1.27-alpine >/dev/null

for p in $BLUE_PORT $GREEN_PORT $PROXY_PORT; do
    for _ in $(seq 50); do curl -sf "localhost:$p/health" >/dev/null && break; sleep 0.2; done
done
echo "blue  :$BLUE_PORT  -> $(curl -s localhost:$BLUE_PORT/health)"
echo "green :$GREEN_PORT  -> $(curl -s localhost:$GREEN_PORT/health)"
echo "proxy :$PROXY_PORT  -> $(curl -s localhost:$PROXY_PORT/health)"
