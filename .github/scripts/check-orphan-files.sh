#!/usr/bin/env bash
# 타깃 폴더 밖에 있는 Swift 파일이나 서로 겹치는 타깃 폴더를 찾으면 실패한다, 둘 다 오류 없이 파일이 빌드에서 빠진다
set -euo pipefail
cd "$(dirname "$0")/../.."
folders=$(mise exec -- tuist dump project | jq -r '.targets[].buildableFolders[].path.pathString + "/"' | LC_ALL=C sort -u)
[ -n "$folders" ] || { echo "::error::Project.swift에서 타깃 폴더를 읽지 못했습니다"; exit 1; }
nested=$(awk 'outer && index($0, outer) == 1 { print outer " > " $0; next } { outer = $0 }' <<< "$folders")
[ -z "$nested" ] || { echo "::error::타깃 폴더가 겹칩니다, 안쪽 폴더는 바깥 폴더를 넣은 타깃에서 빠집니다:"; echo "$nested"; exit 1; }
orphans=$(git ls-files '*.swift' | grep -vE '^(Project|Tuist|Workspace)\.swift$|^Tuist/' | grep -vE "$(sed 's/^/^/' <<< "$folders")" || true)
[ -z "$orphans" ] || { echo "::error::어느 타깃에도 들어 있지 않은 파일입니다:"; echo "$orphans"; exit 1; }
