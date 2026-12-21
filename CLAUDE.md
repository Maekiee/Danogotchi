# CLAUDE.md

## 명령어

빌드와 테스트는 아래 명령 뒤에 인자를 붙여 실행한다.

```sh
xcodebuild -project Danogotchi.xcodeproj -scheme Danogotchi-dev -destination 'platform=iOS Simulator,name=iPhone 17'
```

- 빌드: `build`
- 단위 테스트 전체: `test -only-testing:DanogotchiTests`
- 단위 테스트 하나: `test -only-testing:DanogotchiTests/PetTests` (테스트 하나는 `-only-testing:'DanogotchiTests/PetTests/이름()'`, 괄호가 없으면 0개가 돌고 실패로 보이지 않음)
- 스모크 UI 테스트: `test -testPlan Smoke`
- UI 테스트 전체: `test -only-testing:DanogotchiUITests`
- 린트: `$(find ~/Library/Developer/Xcode/DerivedData/Danogotchi-*/SourcePackages/artifacts -path '*macos/swiftlint' -type f | head -1) lint --quiet`
- 포맷: `swiftformat .` (CI가 PR에서 바뀐 Swift 파일을 `swiftformat --lint`로 검사한다)
- 실패 메시지가 로그에 없으면 `xcrun xcresulttool get test-results tests --path <xcresult 경로>`로 읽는다.

## 테스트

- 수정하는 동안에는 영향받는 단위 테스트만 실행한다.
- 화면을 수정했으면 MobileBuildMCP로 그 화면을 직접 조작하고 스크린샷으로 확인한다.
- 단계별 실행 시점은 `docs/test-types.md`를 따른다.
- UI 테스트에는 `-retry-tests-on-failure -test-iterations 2`를 붙여 한 번만 재시도한다. 그래도 실패하면 실패로 판단한다.
- UI 테스트 파일은 수정하지 않는다. 테스트가 틀렸다고 판단되면 이유를 보고하고 멈춘다.
- `v*.*.*` 태그를 push하면 바로 TestFlight에 배포된다. push하기 전에 UI 테스트 전체를 실행한다.

## 기능 문서 (SDD)

- 새 기능은 코드 작성 전에 intent → spec → plan 순서로 문서를 작성한다
- 문서는 `docs/intents/NNN-slug/`에 두고, sdd-docs 스킬의 템플릿을 따른다
- 각 단계는 내가 승인한 뒤에 다음 단계로 넘어간다
- 구현 중 plan과 달라지면 plan.md의 "계획 변경 기록"을 같은 커밋에서 갱신한다

## 작업 규칙

- `develop/vX.Y.Z`는 `main`에서 만든다. 기능, 리팩터링, 개발 중인 기능의 문서는 `develop/vX.Y.Z`에서 브랜치를 만들어 다시 그 브랜치로 PR을 보낸다.
- CI와 이미 배포된 버전의 문서는 `main`에서 브랜치를 만들어 `main`으로 PR을 보낸다. 단, CI가 `develop/vX.Y.Z`에만 있는 파일(테스트 플랜, 설정 등)을 쓰면 `develop/vX.Y.Z`에서 브랜치를 만들어 그 브랜치로 PR을 보낸다.
- 출시된 버전의 핫픽스는 `main`에서 브랜치를 만들어 `main`으로 PR을 보낸다. 머지 뒤 `main`의 머지 커밋에 패치 버전 태그(예: `v2.5.1`)를 찍는다. App Store에 출시된 버전은 `+N` 태그로 다시 낼 수 없다. 배포 뒤 `main`의 변경을 개발 중인 `develop/vX.Y.Z`에 merge하는 PR을 보낸다.
- PR은 구현을 마친 뒤 `/request-review`로 시작한다. 리뷰 세션 리뷰(최대 3회) → `/simplify` → `swift-simplifier` → `/verify pr` → PR 생성까지 이어진다. `develop/vX.Y.Z`를 `main`으로 보내는 PR도 같다.
- PR 본문은 문제, 결과 동작, 검증 순서로 쓴다.
- PR은 사람이 직접 머지한다. Claude는 머지하거나 자동 머지를 걸지 않는다.
- 유스케이스는 저장소 접근이 있을 때만 만든다. 계산 규칙은 엔티티에 둔다.
- 새 파일에는 최상위 타입을 하나만 둔다. 프로토콜과 기본 구현, 뷰 컨트롤러와 Delegate, `private` 타입, 테스트 더블은 함께 둘 수 있다.
- 주석은 타입과 함수 선언 바로 위에만 개조식 한 줄로 쓴다. 속성, 조건문, `body` 안의 뷰 위에는 쓰지 않는다(SwiftLint `comment_placement`). `swiftlint:`, `MARK:`, `shortcut:` 줄은 예외다.
- 동시성 에러는 격리(`@MainActor`·`actor`)·`Sendable`·`@concurrent`로 고친다. `@unchecked Sendable` 같은 탈출구를 쓰거나 언어 모드를 낮추지 않는다.
- 화면 문구를 추가하면 `Localizable.xcstrings`에 일본어 번역도 넣는다.
- SwiftUI 뷰를 쓰거나 고칠 때는 `docs/swiftui-style.md`를 따른다.

## 주의할 점

- SwiftLint가 잡지 못하는 의존 방향도 지킨다: `Domain`은 `Util`을, `Core`와 `Util`은 `Domain`을, `DesignSystem`은 `Feature`를 쓰지 않는다.
- Xcode 프로젝트가 폴더와 자동 동기화되므로 파일을 추가할 때 `project.pbxproj`를 고치지 않는다.
- `Danogotchi/App/Secret/`은 Git에 없다. 새 worktree에는 기존 작업 폴더의 로컬 훅 `.git/hooks/post-checkout`이 복사해 준다. 훅이 없거나 훅보다 먼저 만든 worktree는 사람이 직접 복사해야 빌드된다. Claude는 이 폴더를 읽거나 복사하지 않는다.
- `Secret/`의 파일을 바꾸면 GitHub secret `APP_SECRETS`도 갱신해야 CI와 배포에 반영된다.
