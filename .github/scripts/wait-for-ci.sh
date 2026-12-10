#!/usr/bin/env bash
# 커밋에서 돈 워크플로가 성공했는지 확인한다, 실행 중이거나 아직 없으면 기다린다
# 사용: wait-for-ci.sh <워크플로 파일> <커밋 SHA> [최대 대기 초, 기본 3600]
set -euo pipefail
workflow=$1 sha=$2 deadline=$((SECONDS + ${3:-3600}))
while :; do
  # 변수에 먼저 담아야 gh 실패 시 set -e가 멈춘다
  run=$(gh run list --workflow "$workflow" --commit "$sha" --limit 1 \
    --json status,conclusion,url -q '.[0] | "\(.status)|\(.conclusion)|\(.url)"')
  # 실행이 없으면 status가 "null", 진행 중이면 conclusion이 빈 문자열
  IFS='|' read -r status conclusion url <<< "$run"
  if [ "$status" = completed ]; then
    [ "$conclusion" = success ] && { echo "CI 통과: $url"; exit 0; }
    echo "::error::태그 커밋의 CI가 통과하지 않았습니다 ($conclusion): $url"; exit 1
  fi
  if [ "$SECONDS" -ge "$deadline" ]; then
    echo "::error::태그 커밋의 $workflow 실행이 없거나 끝나지 않았습니다 ($status)"; exit 1
  fi
  sleep 30
done
