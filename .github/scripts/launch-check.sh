#!/usr/bin/env bash
# 앱을 부팅된 시뮬레이터에 설치·실행하고 30초 뒤에도 프로세스가 살아 있는지 확인한다
# 사용: launch-check.sh <앱.app> [시뮬레이터 UDID, 기본 booted]
set -euo pipefail
app=$1 device=${2:-booted}
bundle_id=$(plutil -extract CFBundleIdentifier raw "$app/Info.plist")
name=$(plutil -extract CFBundleExecutable raw "$app/Info.plist")
stderr=$(mktemp -d)/stderr

xcrun simctl install "$device" "$app"
# -uiTestingReset: UI 테스트처럼 분석 전송과 실제 API 호출을 끔
launched=$(xcrun simctl launch --terminate-running-process --stderr="$stderr" "$device" "$bundle_id" -uiTestingReset) || true
pid=${launched##*: }
echo "실행: $launched"
for _ in {1..30}; do
  sleep 1
  kill -0 "$pid" 2>/dev/null || break
done
if kill -0 "$pid" 2>/dev/null; then echo "통과: 30초 뒤에도 실행 중"; exit 0; fi

echo "::error::앱이 30초 안에 죽었습니다"
# simctl은 --stderr 경로를 시뮬레이터 안의 루트 기준으로 봄, 공개 로그라 앱 출력은 dyld 오류만 보임
grep -ahs -A 2 '^dyld' "$stderr" "$(xcrun simctl getenv "$device" HOME)$stderr" || true
# 크래시 로그는 조금 늦게 생기고, 로컬에서는 다른 시뮬레이터의 로그와 섞여 pid로 고름
for _ in {1..30}; do
  report=$(grep -ls "\"pid\" : $pid," ~/Library/Logs/DiagnosticReports/"$name"-*.ips | tail -1) || true
  if [ -n "$report" ]; then
    # 첫 줄은 요약 JSON이라 뺌
    tail -n +2 "$report" | jq '{exception, termination, asi, frames: [.threads[.faultingThread].frames[:15][]?.symbol]}'
    exit 1
  fi
  sleep 1
done
echo "크래시 로그가 생기지 않았습니다"
exit 1
