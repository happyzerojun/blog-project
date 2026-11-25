#!/usr/bin/env bash
# 측정 1회: bg-probe(GET 15rps)를 켠 채 Deploy 워크플로를 수동 실행하고, 끝나면 결과를 모아요
# 사용: bash loadtest/measure-run.sh <회차 이름>   (예: run1)
# 첫 배포(main push로 자동 실행)는 NO_TRIGGER=1로 실행해서 이미 도는 실행을 따라가요
set -uo pipefail
NAME="${1:?회차 이름}"
REPO=AIP-1/blog-basic-AIGJ_01_007-firstblog
DIR="$(cd "$(dirname "$0")" && pwd)"
OUT="$DIR/results/prod-$NAME.csv"
mkdir -p "$DIR/results"

RATE=15 DURATION="${DURATION:-780}" OUT="$OUT" bash "$DIR/bg-probe.sh" > "$DIR/results/prod-$NAME.probe.log" 2>&1 &
PROBE=$!
sleep 10

if [ -z "${NO_TRIGGER:-}" ]; then
  gh workflow run deploy.yml -R "$REPO" --ref main
  sleep 8
fi
RUN_ID=$(gh run list -R "$REPO" --workflow deploy.yml -L 1 --json databaseId -q '.[0].databaseId')
echo "▶ $NAME: Deploy run $RUN_ID"
gh run watch "$RUN_ID" -R "$REPO" --interval 15 > /dev/null 2>&1
gh run view "$RUN_ID" -R "$REPO" --json conclusion,createdAt,updatedAt,jobs \
  -q '{conclusion, createdAt, updatedAt, deploy: (.jobs[] | select(.name=="deploy") | {startedAt, completedAt, conclusion})}' \
  > "$DIR/results/prod-$NAME.run.json"
gh run view "$RUN_ID" -R "$REPO" --log 2>/dev/null | grep -E "▶|✅|❌" | sed 's/^[^\t]*\t[^\t]*\t//' > "$DIR/results/prod-$NAME.deploy.log"
wait "$PROBE"
cat "$DIR/results/prod-$NAME.run.json"; echo
tail -5 "$DIR/results/prod-$NAME.deploy.log"
tail -6 "$DIR/results/prod-$NAME.probe.log"
