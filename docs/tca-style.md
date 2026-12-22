# TCA 작성 규칙

`Feature/`의 Reducer·Client와 그 테스트를 쓸 때 따르는 규칙을 정리한다. 도구가 검사하는 규칙은 표로만 적고, 도구로 검사하기 어려운 규칙은 "리뷰에서 확인하는 규칙"에 풀어 적는다. 뷰를 나누고 상태를 전달하는 방법은 `docs/swiftui-style.md`를 따른다.

## 도구가 검사하는 규칙

| 규칙 | 도구 | 설정 |
|---|---|---|
| `Action`에 `Equatable`을 붙이지 않는다 | SwiftLint | `tca_action_equatable` |
| `Delegate`는 `@CasePathable enum Delegate: Equatable`로 선언한다 | SwiftLint | `tca_delegate_conformance` |
| `CancelID`는 `private enum`으로 둔다 | SwiftLint | `tca_private_cancel_id` |
| `.run`의 `catch:`를 쓰지 않는다 | SwiftLint | `tca_run_catch` |
| `Reducer/`에서 `Date()`·`UUID()`·`Task.sleep`·무작위 함수를 직접 부르지 않는다 | SwiftLint | `tca_uncontrolled_dependency` |
| `.task`에서 액션을 보내면 `finish()`까지 기다린다 | SwiftLint | `tca_task_without_finish` |
| 여러 줄짜리 `case` 뒤에 빈 줄을 둔다 | SwiftFormat | `blankLineAfterSwitchCase` |

- SwiftLint의 `tca_*` 규칙은 모두 error라 위반하면 빌드가 실패한다.
- `WithViewStore`는 `swiftui_legacy_observation`이 잡는다. `IfLetStore`, `ForEachStore`, `TaskResult` 같은 예전 API는 컴파일러가 경고하므로 규칙을 따로 두지 않는다.

## 리뷰에서 확인하는 규칙

### 구성

- 화면 하나는 `<이름>Feature`, `NavigationStack`이나 모달로 여러 화면을 묶는 기능은 `<이름>FlowFeature`로 짓는다. 앱 루트(`AppFeature`)와 메인(`MainFeature`)은 예외다.
- push는 `StackState`와 `@Reducer enum Path`, 종류가 여럿인 모달은 `@Presents`와 `@Reducer enum Destination`으로 만든다. `State: Equatable`은 파일 아래 `extension`에 적는다.
- 로직이 없는 상세 화면은 reducer를 만들지 않고 값으로 띄운다. push는 `@ReducerCaseIgnored`, 시트는 옵셔널 상태를 쓴다.
- 화면을 추가하면 그 Flow의 `State.visibleScreen`에도 넣는다. 크래시 보고에 남는 화면 이름이 여기서 나온다.

### Action

- 뷰가 보내는 액션은 일어난 일로 짓는다: `closeButtonTapped`, `topicTapped`, `appeared`. 구독을 시작하는 `task`와 다시 읽는 `refresh`는 예외다.
- 비동기 결과는 `<일>Response(Result<값, Error>)` 하나로 받는다. 성공과 실패를 다른 액션으로 나누거나 실패를 `nil`·`Bool`로 바꾸지 않는다. 실패하지 않는 작업은 값을 그대로 넘긴다.
- 상위에는 `delegate`로만 알린다. 상위는 하위의 `delegate`만 받아 처리하고 다른 하위 액션에 반응하지 않는다. 하위 상태가 바뀐 것을 보고 상위 상태를 맞추는 경우는 예외다.
- 같은 reducer 안에서 로직을 나눠 쓰려고 `.send`를 쓰지 않는다. `private func`로 뺀다. `.send`는 `delegate`를 올리거나 상위가 하위에 명령할 때 쓴다.

### Effect

- 의존성 호출은 `.run { [client] send in await send(.xResponse(Result { try await client.x() })) }`로 쓴다. 클로저에는 `client`와 State에서 필요한 값만 캡처한다.
- 바로 돌아오는 읽기(`client.appVersion()`)와 `client.reportError`는 effect 없이 reducer에서 부른다.
- 새 요청이 이전 요청을 대신하면 `.cancellable(id:cancelInFlight: true)`를 붙인다. 취소된 effect의 `send`는 TCA가 버리므로, 늦은 응답을 거르려고 요청 ID를 State에 두지 않는다.
- 겹치면 안 되는 요청은 State의 진행 여부(`isSaving` 등)를 `guard`로 확인한다.

### 오류

- 읽기·네트워크 실패는 `Response`의 실패 case에서 `client.reportError`로 한 번 보고한다. 결과를 State에 쓰지 않는 작업은 effect 안에서 보고한다.
- 로컬 저장 실패는 `saveOrRollback()`이 이미 보고하므로 reducer에서 다시 보고하지 않는다.
- 확인 버튼 하나짜리 알림은 `.notice`를 쓴다. 버튼에 액션이 있는 알림은 파일 아래 `extension AlertState where Action == ...`에 둔다.

### 의존성

- 기능마다 `Reducer/<이름>Client.swift`에 `@DependencyClient struct <이름>Client`를 둔다. Flow와 그 하위 화면은 Client를 함께 쓸 수 있다.
- Client를 받는 프로퍼티 이름은 `client`로 통일한다.
- viewContext 저장소를 쓰는 클로저에는 `@MainActor @Sendable`을 붙인다.
- `State`를 만들 때 ID·시각·무작위 값이 필요하면 `State.init` 안에서 `@Dependency`로 받는다.

### View

- `$store`를 쓰는 뷰만 `@Bindable var store`로 받고, 나머지는 `let store`로 받는다.
- 화면이 나타날 때 한 번 보내는 액션은 `.onAppear { store.send(.appeared) }`로 보낸다. 화면이 사라지면 끊어야 하는 구독만 `.task { await store.send(.task).finish() }`를 쓴다.
- 화면 `#Preview`는 `withDependencies`로 보여 줄 값을 넣는다. 넣지 않은 클로저는 호출될 때 실패를 보고한다.

### 테스트

- Reducer 테스트는 `<이름>FeatureTests`에 `TestStore`로 쓴다.
- 받은 액션은 key path로 확인한다: `receive(\.booksResponse.success)`, `receive(\.delegate.openBook, key)`.
- 상태 변화는 모두 확인한다. 응답 순서가 정해지지 않는 테스트만 `exhaustivity = .off`와 `waitUntil`을 쓴다.
- effect가 끝나는 테스트는 `finish()`로 마친다. 끝나지 않는 구독이나 일부러 멈춰 둔 요청이 남는 테스트만 `skipInFlightEffects()`를 쓴다.
