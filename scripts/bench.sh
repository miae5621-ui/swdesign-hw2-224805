#!/usr/bin/env bash
# 두 배포 방식의 실패 응답 수를 같은 조건(0.1초 간격, 12초 측정, 3초 시점에 배포)으로 비교한다.
#   scripts/bench.sh bluegreen   : switch.sh green
#   scripts/bench.sh samestop    : 같은 포트(8081)의 컨테이너를 멈추고 v0.2.0 으로 다시 띄움
set -euo pipefail
cd "$(dirname "$0")/.."; source deploy/config.sh
mode="${1:?bluegreen|samestop}"; mkdir -p results; log="results/$mode.log"

./deploy/up.sh >/dev/null                      # 매번 블루가 서비스 중인 같은 상태에서 시작
scripts/measure.sh 12 "$log" > "results/$mode.summary" &
mpid=$!; sleep 3

if [ "$mode" = bluegreen ]; then
    ./deploy/switch.sh green
else
    t0=$(date +%s.%N)
    docker rm -f seat-blue >/dev/null
    docker run -d --name seat-blue -p ${BLUE_PORT}:5000 "$IMAGE:v0.2.0" >/dev/null
    until curl -sf localhost:$BLUE_PORT/health >/dev/null; do sleep 0.05; done
    printf '[교체] 컨테이너 멈춤~새 판 응답까지 %.3f 초\n' "$(echo "$(date +%s.%N) - $t0" | bc)"
fi
wait $mpid
echo "[$mode] $(cat results/$mode.summary)   (로그: $log)"
grep -v ' 200 ' "$log" | head -20 || true
