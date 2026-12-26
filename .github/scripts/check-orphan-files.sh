#!/usr/bin/env bash
# 타깃에 넣은 폴더 밖에 있는 Swift 파일을 찾으면 실패한다, 이런 파일은 오류 없이 빌드에서 빠진다
set -euo pipefail
cd "$(dirname "$0")/../.."
folders=$(mise exec -- tuist dump project | jq -r '.targets[].buildableFolders[].path.pathString' | sort -u | sed 's|.*|^&/|')
[ -n "$folders" ] || { echo "::error::Project.swift에서 타깃 폴더를 읽지 못했습니다"; exit 1; }
orphans=$(git ls-files '*.swift' | grep -vE '^(Project|Tuist|Workspace)\.swift$|^Tuist/' | grep -vE "$folders" || true)
[ -z "$orphans" ] || { echo "::error::어느 타깃에도 들어 있지 않은 파일입니다:"; echo "$orphans"; exit 1; }
