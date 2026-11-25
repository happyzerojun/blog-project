#!/usr/bin/env bash
# 운영 블루-그린 배포 외부 실측용 조회 부하 (GET만, 쓰기 요청 없음)
# 사용: RATE=15 DURATION=600 OUT=loadtest/results/run1.csv bash loadtest/bg-probe.sh
# 실패 기준: 5xx, 연결 실패(000), 타임아웃(5초). 결과 요약은 마지막에 출력.
set -uo pipefail

BASE="${BASE:-https://ownlog.java21.net}"
PATHS=(${PATHS:-/api/topics /})          # 로그인 없이 되는 조회 경로
RATE="${RATE:-15}"                       # 초당 요청 수 (10~20 권장, 공용 Nginx 보호)
DURATION="${DURATION:-600}"              # 초
OUT="${OUT:-loadtest/results/run-$(date +%Y%m%d-%H%M%S).csv}"
[ "$RATE" -gt 20 ] && { echo "RATE는 20 이하로만"; exit 1; }

mkdir -p "$(dirname "$OUT")"
echo "epoch_ms,path,code,time_s,curl_exit" > "$OUT"
echo "▶ 시작 $(date '+%F %T') → $BASE, ${RATE}rps, ${DURATION}s, 기록: $OUT"

interval=$(awk "BEGIN{print 1/$RATE}")
end=$(( $(date +%s) + DURATION ))
i=0
while [ "$(date +%s)" -lt "$end" ]; do
  p="${PATHS[$((i % ${#PATHS[@]}))]}"
  (
    ts=$(perl -MTime::HiRes=time -e 'printf "%d", time*1000')
    r=$(curl -s -o /dev/null --max-time 5 -w '%{http_code},%{time_total}' "$BASE$p"); ec=$?
    echo "$ts,$p,$r,$ec" >> "$OUT"
  ) &
  i=$((i + 1))
  sleep "$interval"
done
wait
echo "▶ 종료 $(date '+%F %T')"

# 요약 (macOS 기본 awk로 동작)
n=$(($(wc -l < "$OUT") - 1))
f=$(awk -F, 'NR>1 && ($3=="000" || $3>=500 || $5!=0)' "$OUT" | wc -l | tr -d ' ')
p95=$(tail -n +2 "$OUT" | cut -d, -f4 | sort -n | awk -v n="$n" 'NR==int(n*0.95+0.999){print; exit}')
echo "총 ${n}건 / 실패 ${f}건 / p95 ${p95}s"
awk -F, 'NR>1 && ($3=="000" || $3>=500 || $5!=0) {print ($5==28?"timeout":($3=="000"?"conn(exit "$5")":$3))}' "$OUT" | sort | uniq -c
