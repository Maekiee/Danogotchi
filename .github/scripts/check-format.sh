#!/usr/bin/env bash
# base 브랜치와 갈라진 뒤 바뀐 Swift 파일만 SwiftFormat으로 검사한다
# 사용: check-format.sh <base 커밋>, 실행 파일은 SWIFTFORMAT로 바꿀 수 있다
set -euo pipefail
# 작업 트리와 비교하므로 로컬에서는 커밋 전 변경도 검사한다
# shortcut: 추적하지 않는 새 파일은 빠진다, 로컬 커밋 전 검사로도 쓰게 되면 git ls-files --others를 더한다
files=$(git diff --name-only --diff-filter=d "$(git merge-base "$1" HEAD)" -- '*.swift')
if [ -z "$files" ]; then echo "검사할 Swift 파일 없음"; exit 0; fi
tr '\n' '\0' <<< "$files" | xargs -0 "${SWIFTFORMAT:-swiftformat}" --lint
