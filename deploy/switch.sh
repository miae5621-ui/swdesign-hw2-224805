#!/usr/bin/env bash
# 사용법: ./deploy/switch.sh green|blue
# 대상의 /health 가 정상일 때만 nginx upstream 을 바꾸고 무중단 reload 한다.
set -euo pipefail
source "$(dirname "$0")/config.sh"
target="${1:?green 또는 blue}"
case "$target" in
    blue)  port=$BLUE_PORT ;;
    green) port=$GREEN_PORT ;;
    *) echo "알 수 없는 대상: $target" >&2; exit 2 ;;
esac

start=$(date +%s.%N)
health=$(curl -sf --max-time 2 "localhost:$port/health" || true)
if ! grep -q '"status": *"ok"' <<<"$health"; then
    echo "[중단] $target(:$port) /health 비정상 -> 전환하지 않음 (응답: ${health:-없음})" >&2
    exit 1
fi
echo "[확인] $target /health = $health"

conf="$DEPLOY_DIR/nginx/upstream/active.conf"
cp "$conf" "$conf.bak"
echo "upstream app { server 127.0.0.1:${port}; }  # $target" > "$conf"
if ! docker exec seat-proxy nginx -t -q; then
    mv "$conf.bak" "$conf"; echo "[중단] nginx 설정 오류 -> 원복" >&2; exit 1
fi
docker exec seat-proxy nginx -s reload      # 기존 연결은 끝까지 처리, 새 연결부터 새 대상으로

# reload 는 비동기이고 옛 worker 가 잠깐 남은 요청을 처리하므로,
# 프록시가 새 판을 연속 5번 돌려줄 때까지 기다린다
want=$(sed -E 's/.*"version": *"([^"]+)".*/\1/' <<<"$health")
ok=0
for _ in $(seq 200); do
    if curl -s "localhost:$PROXY_PORT/health" | grep -q "\"$want\""; then
        ok=$((ok+1)); [ $ok -ge 5 ] && break
    else
        ok=0
    fi
    sleep 0.02
done
end=$(date +%s.%N)
echo "[완료] proxy -> $target : $(curl -s localhost:$PROXY_PORT/health)"
printf '[시간] %.3f 초\n' "$(echo "$end - $start" | bc)"
