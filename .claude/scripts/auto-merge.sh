#!/bin/bash
# develop/** PR에만 자동 머지를 건다, main PR은 사람이 머지
set -euo pipefail
pr="${1:?PR 번호}"
[[ "$pr" =~ ^[0-9]+$ ]] || { echo "PR 번호만 받는다" >&2; exit 2; }
base=$(gh pr view "$pr" --json baseRefName -q .baseRefName)
[[ "$base" == develop/* ]] || { echo "base가 ${base}라 자동 머지를 걸지 않는다" >&2; exit 1; }
# 체크가 이미 끝난 PR에는 자동 머지를 걸 수 없어 바로 머지, 필수 체크는 ruleset이 지킨다
gh pr merge "$pr" --auto --merge 2>/dev/null || gh pr merge "$pr" --merge
