#!/usr/bin/env bash
# 코드에는 있고 Localizable.xcstrings에는 없는 문구를 출력한다, 먼저 Debug로 빌드해야 함
# Preview와 DEBUG에서만 쓰는 9개와 빈 문자열은 늘 나온다
# 사용: scripts/missing-strings.sh <DerivedData 폴더>
set -euo pipefail
export LC_ALL=C   # 한글 정렬 순서를 고정
catalog="$(dirname "$0")/../Danogotchi/App/Localizable.xcstrings"
objects="$1/Build/Intermediates.noindex/Danogotchi.build"
if [ -z "$(find "$objects" -name '*.stringsdata' -print -quit 2>/dev/null)" ]; then
  echo "문구 자료가 없습니다, 먼저 빌드하세요: $1" >&2
  exit 1
fi
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
cp "$catalog" "$tmp/Localizable.xcstrings"   # sync는 파일 이름을 테이블 이름으로 봄
find "$objects" -name '*.stringsdata' -print0 |
  xargs -0 xcrun xcstringstool sync "$tmp/Localizable.xcstrings" --skip-marking-strings-stale --stringsdata
keys() { jq -r '.strings | keys[]' "$1" | sort; }
comm -13 <(keys "$catalog") <(keys "$tmp/Localizable.xcstrings")
