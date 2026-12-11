#!/bin/bash
# develop/** PR에만 자동 머지를 건다, main PR은 사람이 머지
set -euo pipefail
pr="${1:?PR 번호}"
[[ "$pr" =~ ^[0-9]+$ ]] || { echo "PR 번호만 받는다" >&2; exit 2; }
read -r base sha < <(gh pr view "$pr" --json baseRefName,headRefOid -q '"\(.baseRefName) \(.headRefOid)"')
[[ "$base" == develop/* ]] || { echo "base가 ${base}라 자동 머지를 걸지 않는다" >&2; exit 1; }
# 확인한 커밋에만 머지되게 묶고, 체크가 이미 끝나 자동 머지를 걸 수 없을 때(clean status)만 바로 머지
if ! err=$(gh pr merge "$pr" --auto --merge --match-head-commit "$sha" 2>&1); then
  [[ "$err" == *"clean status"* ]] || { echo "$err" >&2; exit 1; }
  gh pr merge "$pr" --merge --match-head-commit "$sha"
fi
