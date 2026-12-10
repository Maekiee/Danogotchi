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
xcrun simctl bootstatus "$udid" -b
