# CLAUDE.md

## 명령어

프로젝트는 Tuist로 생성하고 Git에 넣지 않는다. 빌드와 테스트는 아래 명령 뒤에 인자를 붙여 실행한다.

```sh
xcodebuild -workspace Danogotchi.xcworkspace -scheme Danogotchi-dev -destination 'platform=iOS Simulator,name=iPhone 17'
```

- 프로젝트 생성: `mise exec -- tuist generate --no-open`(mise는 `brew install mise`). `Danogotchi.xcodeproj/project.pbxproj`가 없을 때(새 worktree, `main`에 다녀온 뒤)와 `Project.swift`, `Workspace.swift`, `Tuist/`, `mise.toml`이 바뀌었을 때 실행한다. `Data/Local`의 Swift 파일을 지우거나 이름을 바꿨을 때(안 하면 "Build input file cannot be found"로 실패)와 `DesignSystem`에 색을 더하거나 색 이름을 바꿨을 때(안 하면 `AppColor.swift`에서 컴파일 오류)도 실행한다. `Data`나 `DesignSystem` 바로 아래에 새 폴더를 만들면 `Project.swift`에 적는다.
- 빌드: `build`
- Unit: `test -testPlan Unit`, Integration: `test -testPlan Integration`, 둘 다: `test -skip-testing:DanogotchiUITests`
- `Domain`, `Data`(`Core`·`Util` 포함), `Feature`(`DesignSystem` 포함)의 테스트는 앱을 빌드하지 않는 같은 이름의 스킴으로 돌린다. 예: `-scheme Feature … test -only-testing:FeatureTests/LibraryFeatureTests` (테스트 하나는 `-only-testing:'FeatureTests/LibraryFeatureTests/이름()'`, 괄호가 없으면 0개가 돌고 실패로 보이지 않음)
- `DanogotchiTests/App`의 테스트(앱 조립, 창이나 앱 설정값이 필요한 것, Live)는 앱 스킴으로 돌린다. 예: `test -only-testing:DanogotchiTests/LiveClientsTests`
- 스모크 UI 테스트: `test -testPlan Smoke`
- UI 테스트 전체: `test -only-testing:DanogotchiUITests`
- 린트: `$(find ~/Library/Developer/Xcode/DerivedData/Danogotchi-*/SourcePackages/artifacts -path '*macos/swiftlint' -type f | head -1) lint --quiet`
- 포맷: `swiftformat .` (CI가 PR에서 바뀐 Swift 파일을 `swiftformat --lint`로 검사한다)
- 실패 메시지가 로그에 없으면 `xcrun xcresulttool get test-results tests --path <xcresult 경로>`로 읽는다.

## 테스트

- 수정하는 동안에는 영향받는 단위 테스트만 실행한다.
- 화면을 수정했으면 MobileBuildMCP로 그 화면을 직접 조작하고 스크린샷으로 확인한다.
- 단계별 실행 시점은 `docs/rules/test-types.md`를 따른다.
- UI 테스트에는 `-retry-tests-on-failure -test-iterations 2`를 붙여 한 번만 재시도한다. 그래도 실패하면 실패로 판단한다.
- 기존 UI 테스트의 순서와 검증 내용은 수정하지 않는다. 테스트가 틀렸다고 판단되면 이유를 보고하고 멈춘다. 화면의 이름이나 식별자를 바꿨을 때 `DanogotchiUITests/Screens/`의 요소 찾기를 고치는 것과 새 시나리오를 추가하는 것은 할 수 있고, 무엇을 바꿨는지 보고한다.
- `v*.*.*` 태그를 push하면 바로 TestFlight에 배포된다. push하기 전에 태그할 커밋이 들어온 `main` PR의 CI에서 UI 테스트 전체와 `release-build`(서명과 내보내기)가 통과했는지 확인한다.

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
- 유스케이스는 한 줄 전달이거나 저장소가 없어도 만든다. Domain 프로토콜로 표현한 기기 기능(발음 등)도 유스케이스로 감싼다. Domain 프로토콜이 없는 시스템 호출(메일 전송 가능 여부 등)만 클라이언트의 클로저로 둔다. 자세한 기준은 `docs/rules/architecture-rules.md`를 따른다.
- 계산 규칙은 엔티티에 둔다. 엔티티의 값을 정하거나 바꾸거나 검사하는 규칙(초기 수치, 레벨업, 단어 복사, 답안 유효성)은 Domain 엔티티나 그 확장에 쓴다. 유스케이스는 읽기 → 엔티티 규칙 → 저장 순서를 조율하고, 여러 엔티티가 필요한 계산만 직접 한다. 저장소 구현은 저장과 변환만 맡는다.
- 외부 API의 코드와 필드 모양(날씨 코드, 아이콘 코드)은 `Data/Remote`의 DTO에서 Domain 타입으로 바꾼다. Domain에는 앱이 쓰는 값만 둔다.
- 저장소 프로토콜에는 앱 코드가 부르는 메서드만 선언한다. 테스트 준비에만 쓰는 메서드는 구현 타입에만 둔다.
- 새 파일에는 최상위 타입을 하나만 둔다. 프로토콜과 기본 구현, 뷰 컨트롤러와 Delegate, `private` 타입은 함께 둘 수 있다. Mock과 Fake는 `Danogotchi/DomainTesting/`에 둔다.
- 주석은 타입과 함수 선언 바로 위에만 개조식 한 줄로 쓴다. 속성, 조건문, `body` 안의 뷰 위에는 쓰지 않는다(SwiftLint `comment_placement`). `swiftlint:`, `MARK:`, `shortcut:` 줄은 예외다.
- 동시성 에러는 격리(`@MainActor`·`actor`)·`Sendable`·`@concurrent`로 고친다. `@unchecked Sendable` 같은 탈출구를 쓰거나 언어 모드를 낮추지 않는다. SDK 타입을 상속할 때처럼 피할 수 없으면 `swiftlint:disable:next`에 이유를 적는다.
- 화면 문구를 추가하면 `Localizable.xcstrings`에 문구와 일본어 번역을 직접 넣고 `extractionState`는 `manual`로 둔다. 빠진 문구는 Debug로 빌드한 뒤 `scripts/missing-strings.sh <DerivedData 폴더>`로 찾는다.
- Domain·Data·`App/DI`·Mock을 쓰거나 고칠 때는 `docs/rules/architecture-rules.md`를 따른다.
- SwiftUI 뷰를 쓰거나 고칠 때는 `docs/rules/swiftui-style.md`를 따른다.
- Reducer·Client와 그 테스트를 쓰거나 고칠 때는 `docs/rules/tca-rules.md`를 따른다.

## 애매할 때 정하는 기준

린트가 정하지 못하는 것만 적는다. 괄호는 `docs/rules/`의 규칙 번호이고, 번호가 없으면 `swiftui-style.md`의 규칙이다. 여기에도 없으면 추측하지 말고 묻는다.

- `Bool` State: 작업의 진행이면 enum으로 둔다. 시트 표시, 편집 모드, 토글 값은 `Bool`로 둔다. 린트는 `isLoading` 같은 이름만 잡는다(1-6).
- 문구 위치: 화면에 하나뿐이고 조건에 따라 달라지면 State의 computed property, 고정 문구·형식만 바꾸는 문구·목록 행의 문구는 View에 둔다(1-10).
- 화면 시작: 한 번 읽으면 `onAppear`, 화면이 사라질 때 끊을 구독이면 `.task`와 `finish()`를 쓴다(1-7).
- 오류 보고: `.failure`를 받은 Reducer에서 한 번만 한다. 결과를 State에 쓰지 않는 작업만 Effect 안에서 한다. 오류가 아닌 "없음"은 옵셔널로 보낸다(1-8, U7).
- Action 이름: 셀·카드 전체를 누르면 `~Tapped`, 버튼을 누르면 `~ButtonTapped`(2-4).
- 바인딩: 저장만 하면 `BindableAction`, 바뀔 때 로직이 실행되면 개별 Action과 `.sending`을 쓴다(2-5).
- 닫은 뒤 할 일: 스와이프로 닫으면 `delegate(.close)`가 오지 않는다. 값이 바뀐 때 `delegate(.didSave)`를 보내고, 닫힐 때마다 할 일은 `.dismiss`·`.popFrom`에서도 처리한다(6-3).
- `@State`와 State: 스크롤 위치, 드래그 중인 값처럼 reducer가 알 필요 없는 값만 `@State`에 둔다.
- 뷰 분리: 길이로 나누지 않는다. 자주 바뀌는 값을 읽는 부분은 작아도 나눈다. 두 화면 이상이 쓰면 `DesignSystem/Components/`에 둔다.
- 흰색·검은색: 다크 모드에서도 바뀌지 않는 배경(파스텔 카드, 사진) 위에서만 `AppColor.white`·`AppColor.black`을 쓴다. 그 밖에는 의미 토큰을 쓴다.
- 토큰에 없는 숫자: 한 파일에서만 쓰면 숫자로 두고, 두 파일 이상이면 토큰과 `.swiftlint.yml`의 `swiftui_token_literal` 목록에 추가한다.
- 이미지 접근성: 뜻이 있으면 `accessibilityLabel`, 장식이면 `accessibilityHidden(true)`를 붙인다.
- 모양이 섞인 글자: 문장이면 `Text` 보간, 숫자와 단위처럼 줄이 바뀌지 않는 짧은 조합이면 `HStack`을 쓴다.
- `integration` 태그: Repository·ApiClient·영속화를 확인하거나 두 계층 이상을 실제 구현으로 이으면 붙인다(`test-types.md`).
- 린트가 틀렸다고 판단되면 규칙을 고치거나 끄지 말고 `// swiftlint:disable:next <규칙> - <이유>`를 붙이고 보고한다.

## 주의할 점

- 모듈이 쓸 수 있는 대상은 `Project.swift`에 적고, 적지 않은 모듈을 import하면 빌드가 실패한다. `App`은 전부, `Feature/`의 화면 모듈은 `FeatureSupport`·`Domain`·`DesignSystem`·`Util`(`FeatureMain`만 나머지 네 묶음도), `FeatureSupport`는 없음, `DesignSystem`은 `Domain`·`Util`, `Data`는 `Domain`·`Core`·`Util`, `Vendor`(Firebase·Amplitude를 쓰는 구현)는 `Domain`·`Util`, `Core`는 `Util`, `Domain`과 `Util`은 없음. `DomainTesting`은 `Domain`만 쓰고, `App`·테스트·`#Preview`에서만 쓴다.
- SwiftLint가 잡지 못하는 의존 방향도 지킨다: `Core`와 `Util`은 `Domain`을, `DesignSystem`은 `Feature`를 쓰지 않는다.
- 프로젝트 설정은 `Project.swift`와 `Tuist/`에서 고친다. 생성된 `Danogotchi.xcodeproj`는 고치지 않는다. 타깃 폴더와 자동 동기화되므로 파일을 추가할 때는 아무것도 고치지 않는다.
- `Danogotchi/App/Secret/`은 Git에 없다. 새 worktree에는 기존 작업 폴더의 로컬 훅 `.git/hooks/post-checkout`이 복사하고 프로젝트를 생성해 준다. 훅이 없거나 훅보다 먼저 만든 worktree는 사람이 직접 복사한 뒤 생성해야 빌드된다. Claude는 이 폴더를 읽거나 복사하지 않는다.
- `Secret/`의 파일을 바꾸면 GitHub secret `APP_SECRETS`도 갱신해야 CI와 배포에 반영된다.
