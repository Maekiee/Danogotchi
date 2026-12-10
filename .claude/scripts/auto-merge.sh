#!/bin/bash
# develop/** PR에만 자동 머지를 건다, main PR은 사람이 머지
set -euo pipefail
pr="${1:?PR 번호}"
[[ "$pr" =~ ^[0-9]+$ ]] || { echo "PR 번호만 받는다" >&2; exit 2; }
base=$(gh pr view "$pr" --json baseRefName -q .baseRefName)
[[ "$base" == develop/* ]] || { echo "base가 ${base}라 자동 머지를 걸지 않는다" >&2; exit 1; }
gh pr merge "$pr" --auto --merge
