---
name: request-review
description: 구현 세션(A)에서 herdr로 리뷰 세션(B)을 열거나 다시 써서 리뷰를 요청한다. 구현을 마치고 리뷰를 받을 때, 리뷰 지적을 반영한 뒤 다시 리뷰를 받을 때, B가 보낸 `[리뷰 결과 N회차]`를 받았을 때 사용.
---

# request-review

리뷰 세션(B)에 `/report-review`를 보내고 기다리지 않고 턴을 끝낸다. 결과는 B가 이 세션에 메시지로 보낸다.

## 순서

1. `test "${HERDR_ENV:-}" = 1`이 실패하면 herdr 밖이라고 알리고 멈춘다.
2. 바뀐 파일을 모두 커밋한다. 리뷰 범위를 커밋으로 정하기 때문이다. `git status --short`가 비어 있어야 한다.
3. 회차와 범위를 정한다. 회차는 직전에 받은 `[리뷰 결과 N회차 ...]`의 N + 1이고, 받은 적이 없으면 1이다. 알 수 없으면 사용자에게 묻는다.
   - 1회차: PR 대상 브랜치(CLAUDE.md 작업 규칙, 보통 `develop/vX.Y.Z`)를 `git fetch`한 뒤 `origin/<대상>...HEAD`. 대상이 불분명하면 사용자에게 묻는다.
   - 2·3회차: `<직전 요청 때 HEAD>..HEAD`. 직전 지적마다 처리(고침 / 안 고침 + 이유)를 한 줄씩 함께 보낸다.
   - 4회차부터는 사용자가 "결과를 받은 뒤"의 확인에서 승인했을 때만 보내고, 요청 끝에 `사용자 승인`을 적는다.
4. B 이름: `review-` + worktree 폴더 이름에서 `Danogotchi-iOS-`를 뗀 소문자, 32자 이내.
   ```sh
   name="review-$(basename "$(git rev-parse --show-toplevel)" | sed -E 's/^Danogotchi-iOS-?//' | tr 'A-Z' 'a-z')"; name="${name:0:32}"
   ```
5. B가 없으면 연다. `herdr agent get "$name"`이 성공하면 그 세션을 다시 쓴다(이전 회차 맥락이 남아 있다).
   ```sh
   pane=$(herdr pane split --current --direction right --cwd "$PWD" --no-focus | jq -r '.result.pane.pane_id')
   herdr agent start "$name" --kind claude --pane "$pane"
   ```
   현재 pane이 좁으면 `--direction down`을 쓴다(`herdr pane layout --current`로 확인).
6. 요청을 보낸다. `--wait`는 붙이지 않는다.
   ```sh
   herdr agent prompt "$name" "/report-review <회차> <범위> $HERDR_PANE_ID
   <2회차부터: 직전 지적별 처리>"
   ```
   `agent_blocked`가 나오면 B 화면을 `herdr agent read "$name" --source recent-unwrapped --lines 60`으로 확인하고 사용자에게 넘긴다. 대신 답하지 않는다.
7. 사용자에게 회차, 범위, B 이름을 한 줄로 알리고 턴을 끝낸다.

## 결과를 받은 뒤

B가 보낸 `[리뷰 결과 N회차 | 범위]` 메시지를 받으면 따른다.

- `지적 없음`: 리뷰를 끝내고 `/simplify` → `swift-simplifier`(범위 `origin/<대상>...HEAD`를 넘긴다) → `/verify pr` 순서로 진행한다. 끝나면 사용자에게 `/ship`을 입력하라고 알린다.
- 지적이 있으면 지적마다 고치거나, 고치지 않는 이유를 한 줄로 남긴다. 고친 것을 커밋한다.
  - 1·2회차: 커밋한 뒤 바로 이 skill로 다음 회차를 요청한다.
  - 3회차 이상: 커밋한 뒤 다음 회차를 요청하지 않고, 지금까지의 회차별 지적과 처리를 정리해 AskUserQuestion으로 묻는다. 선택지: 리뷰 한 번 더 / 리뷰를 끝내고 `/simplify`부터 진행 / 멈추고 직접 확인.
