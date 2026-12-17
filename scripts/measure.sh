#!/usr/bin/env bash
# 사용법: scripts/measure.sh <초> <로그파일>   프록시에 0.1초 간격으로 요청하고 실패 수를 센다.
url="${URL:-http://localhost:8080/health}"; dur="${1:-10}"; log="${2:-/dev/stdout}"
: > "$log"; end=$(( $(date +%s) + dur )); total=0; fail=0
while [ "$(date +%s)" -lt "$end" ]; do
    out=$(curl -s --max-time 1 -w ' %{http_code}' "$url" 2>/dev/null) ; code="${out##* }"
    total=$((total+1))
    if [ "$code" != "200" ]; then fail=$((fail+1)); fi
    ver=$(grep -oE '"version": *"[^"]+"' <<<"$out" | grep -oE '[0-9.]+' || echo -)
    echo "$(date +%T.%3N) $code $ver" >> "$log"
    sleep 0.1
done
echo "total=$total fail=$fail"
