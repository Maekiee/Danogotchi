---
name: request-review
description: 구현 세션(A)에서 herdr로 리뷰 세션(B)을 열거나 다시 써서 리뷰를 요청한다. 구현을 마치고 리뷰를 받을 때, 리뷰 지적을 반영한 뒤 다시 리뷰를 받을 때, B가 보낸 `[리뷰 결과 N회차]`를 받았을 때 사용. 리뷰가 끝나면 대상 브랜치(develop 브랜치, 또는 develop 브랜치에서 실행하면 main)로 PR까지 만든다.
---

# request-review

리뷰 세션(B)에 `/report-review`를 보내고 기다리지 않고 턴을 끝낸다. 결과는 B가 이 세션에 메시지로 보낸다.

## 순서

1. `test "${HERDR_ENV:-}" = 1`이 실패하면 herdr 밖이라고 알리고 멈춘다.
2. 바뀐 파일을 모두 커밋한다. 리뷰 범위를 커밋으로 정하기 때문이다. `git status --short`가 비어 있어야 한다.
3. 회차와 범위를 정한다. 회차는 직전에 받은 `[리뷰 결과 N회차 ...]`의 N + 1이고, 받은 적이 없으면 1이다. 알 수 없으면 사용자에게 묻는다.
   - 1회차: `origin/<대상>...HEAD`.
     - 지금 브랜치가 `develop/v*`이면 출시 PR이라 대상은 `main`이다.
     - 그 밖에는 이 브랜치가 갈라져 나온 develop 브랜치다. HEAD에만 있는 커밋이 가장 적은 원격 브랜치를 고른다.
       ```sh
       git fetch -q origin
       for r in origin/main $(git for-each-ref --format='%(refname:short)' 'refs/remotes/origin/develop/v*'); do echo "$(git rev-list --count "$r..HEAD") ${r#origin/}"; done | sort -n | head -2
       ```
       첫 줄이 `develop/v*`이고 둘째 줄보다 수가 적을 때만 그 브랜치를 대상으로 쓴다. 첫 줄이 `main`이거나 수가 같으면 사용자에게 묻는다.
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

- `지적 없음`: 리뷰를 끝내고 "마무리"로 간다.
- 지적이 있으면 지적마다 고치거나, 고치지 않는 이유를 한 줄로 남긴다. 고친 것을 커밋한다.
  - 1·2회차: 커밋한 뒤 바로 이 skill로 다음 회차를 요청한다.
  - 3회차 이상: 커밋한 뒤 다음 회차를 요청하지 않고, 지금까지의 회차별 지적과 처리를 정리해 AskUserQuestion으로 묻는다. 선택지: 리뷰 한 번 더 / 리뷰를 끝내고 마무리 진행 / 멈추고 직접 확인.

## 마무리

1. `/simplify` → `swift-simplifier`(범위 `origin/<대상>...HEAD`를 넘긴다) 순서로 실행하고, 바뀐 것을 커밋한다.
2. `/verify pr`을 실행한다. 실패해서 사람에게 넘겼으면 여기서 멈추고 PR을 만들지 않는다.
3. `git push -u origin HEAD`로 push한다.
4. 이 브랜치의 PR이 이미 있으면(`gh pr view --json url`이 성공) push만 하고 5로 간다. 없으면 1회차의 대상 브랜치로 PR을 만든다.
   ```sh
   gh pr create --base "<대상>" --title "<type>: <요약>" --body-file - <<'EOF'
   <문제 / 결과 동작 / 검증 순서의 본문>
   EOF
   ```
   - 제목은 커밋 메시지 형식(`feat:`, `fix:`, `chore:` 등 + 한국어 요약)을 따른다.
   - 검증에는 `/verify pr` 결과와 리뷰 회차별 지적·처리 요약을 넣는다.
   - 마지막 줄은 `🤖 Generated with [Claude Code](https://claude.com/claude-code)`.
5. 머지하지 않고 자동 머지도 걸지 않는다. PR 링크를 사용자에게 알린다.
