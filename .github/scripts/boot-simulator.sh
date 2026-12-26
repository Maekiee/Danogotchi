#!/usr/bin/env bash
# xcodebuild destination의 시뮬레이터를 부팅하고 시스템 앱·서비스가 준비될 때까지 기다린다
# 사용: boot-simulator.sh "platform=iOS Simulator,name=iPhone 17,OS=27.2"
set -euo pipefail
# 막 부팅된 시뮬레이터에서는 앱 시작 중 알림 센터 호출이 몇 분씩 멈춰 테스트 러너가 연결되지 않음
name=$(sed -E 's/.*name=([^,]+).*/\1/' <<< "$1")
os=$(sed -E 's/.*OS=([^,]+).*/\1/' <<< "$1")
runtime="com.apple.CoreSimulator.SimRuntime.iOS-${os//./-}"
udid=$(xcrun simctl list devices available -j |
  jq -r --arg rt "$runtime" --arg n "$name" '.devices[$rt][]? | select(.name == $n) | .udid' | head -1)
if [ -z "$udid" ]; then echo "::error::시뮬레이터를 찾지 못했습니다: $1"; exit 1; fi
# 부팅 중 CoreSimulatorService 연결이 끊기는 러너가 있어 한 번만 다시 부팅
if ! xcrun simctl bootstatus "$udid" -b; then
  echo "::warning::시뮬레이터 부팅 실패, 한 번 다시 시도합니다: $1"
  xcrun simctl shutdown "$udid" 2>/dev/null || true
  sleep 5
  xcrun simctl bootstatus "$udid" -b
fi
# 기본 사진이 준비되지 않은 채 부팅되는 러너가 있어, 사진첩 UI 테스트가 고를 작은 사진(320×160)을 직접 넣음
xcrun simctl addmedia "$udid" "$(dirname "$0")/../../DanogotchiTests/Support/Base/Fixtures/theme-pattern.heic"
# 사진 앱을 한 번 띄워 사진첩 준비를 테스트 전에 끝냄, 느린 러너에서 사진 선택 화면이 늦게 뜨는 것을 줄임
# shortcut: 10초는 어림값, 사진첩 테스트가 다시 흔들리면 사진첩 준비 완료를 확인하는 방법으로 바꾼다
xcrun simctl launch "$udid" com.apple.mobileslideshow >/dev/null
sleep 10
xcrun simctl terminate "$udid" com.apple.mobileslideshow
