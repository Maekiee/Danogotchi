---
name: verify
description: 변경을 실제로 빌드·테스트·실행해 확인하고 근거와 함께 보고한다. 커밋 전에는 `/verify`(변경한 부분), PR 전에는 `/verify pr`(전체 흐름 + 변경 기능)로 쓴다. "검증해줘", "확인해줘" 요청이나 커밋·PR 직전에 사용.
---

# verify

변경을 실제로 실행해 확인한다. 명령은 CLAUDE.md "명령어"를 쓰고, 실행 시점은 `docs/rules/test-types.md`의 실행 시점표를 따른다.

## 범위

- `/verify`: 커밋 전. 변경한 부분만 확인한다.
- `/verify pr`: PR 전. 변경한 기능에 더해 앱 전체 흐름(온보딩 → 캐릭터 → 단어장 → 퀴즈 → 완료 → 캘린더·학습 통계 → 설정)을 확인한다.

## 순서

1. 바뀐 파일 파악: `/verify`는 `git status --short`, `/verify pr`은 `git diff --name-only origin/<PR 대상>...HEAD`(develop 브랜치에서 main으로 보낼 때는 `origin/main`).
2. 포맷·린트: 바뀐 Swift 파일에 `swiftformat`을 실행한 뒤 린트한다.
3. 빌드: `build`.
4. 테스트
   - `/verify`: 바뀐 타입의 테스트 클래스(`<타입>Tests`)만 실행한다. 대응 테스트가 없으면 없다고 적는다.
   - `/verify pr`: `test -testPlan Unit`, `test -testPlan Integration`.
5. 화면: `Feature/`, `DesignSystem/`, `Localizable.xcstrings`가 바뀌었으면 `mobilebuildmcp-cli` 스킬로 앱을 실행하고, 그 화면까지 이동해 바뀐 동작을 직접 조작한 뒤 스크린샷을 찍는다. 화면이 바뀌지 않았으면 건너뛰고 이유를 적는다.
6. 보고

## 실패하면

- 원인을 고친 뒤 실패한 단계부터 다시 실행한다.
- 같은 단계가 3번 고쳐도 실패하면 멈춘다. 실패 내용, 시도한 수정, 추정 원인을 보고하고 사람에게 넘긴다.
- 기존 UI 테스트의 순서와 검증 내용은 고치지 않는다. 고칠 수 있는 범위는 `CLAUDE.md`의 "테스트"를 따른다. 테스트가 틀렸다고 판단되면 이유를 보고하고 멈춘다.
- 실패를 없애려고 테스트를 지우거나 건너뛰지 않는다.

## 보고

단계마다 한 줄로 쓴다: 실행한 것, 결과(통과/실패/건너뜀과 그 이유), 근거(통과한 테스트 수, 스크린샷 경로). 확인하지 못한 것도 적는다.
