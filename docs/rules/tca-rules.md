# TCA 코드 규칙

- 기준: TCA 1.27.1, Swift 6, iOS 17+, Xcode 27 (2026-12-22 확인)
  - 프로젝트는 아직 TCA 1.26.2를 쓴다. 이 규칙을 적용할 때 1.27.1로 올린다.
- 전제: Clean Architecture + TCA, SwiftUI
- 레이어, UseCase, Client, 테스트 더블은 `docs/rules/architecture-rules.md`를, 뷰 작성은 `docs/rules/swiftui-style.md`를 따른다. P·A·D·U로 시작하는 번호는 `docs/rules/architecture-rules.md`의 규칙 번호다.
- 상태 표시
  - **[필수]**: 공식 문서나 메인테이너의 근거가 있는 규칙
  - **[제안]**: 관행이나 팀 판단이 섞여 있어 합의가 필요한 규칙
  - **[확정]**: `docs/rules/architecture-rules.md`나 이 문서를 만들며 정한 규칙

## 1. Reducer와 Effect

### 1-1. 공유 로직은 메서드로 만든다 [필수]

같은 기능 안에서 로직을 재사용하려고 Action을 보내지 않는다. Action은 메서드보다 비용이 크고, 테스트마다 `receive` 단언이 늘어난다. `.send`는 `delegate`를 올리거나 부모가 자식에게 시킬 때만 쓴다.

```swift
// Bad
case .refreshButtonTapped:
  return .send(.load)

// Good
case .appeared, .refreshButtonTapped:
  return load(&state)
```

### 1-2. `.run`에는 필요한 값만 캡처한다 [필수]

`inout state`는 `@Sendable` 클로저에서 캡처할 수 없다.

```swift
return .run { [client, id = state.id] send in
  await send(.itemResponse(Result { try await client.fetchItem(id) }))
}
```

바로 돌아오는 읽기(`client.appVersion()`)와 `client.reportError`는 Effect 없이 Reducer에서 부른다. `@MainActor`를 붙인 클로저(4-4)는 Reducer에서 부르면 컴파일되지 않으므로 Effect에서 부른다.

### 1-3. Reducer에서 무거운 계산을 하지 않는다 [필수]

Reducer는 메인 스레드에서 실행된다. CPU를 많이 쓰는 작업은 Effect로 옮기고, 계산 함수에 `@concurrent`를 붙인다. `@concurrent`가 없으면 메인에서 부른 `async` 함수는 그대로 메인에서 돈다.

### 1-4. Action 처리 중에 다른 Action을 동기적으로 보내지 않는다 [필수]

정의되지 않은 동작이다. 지금은 런타임 경고가 나오고, 이후 버전에서는 precondition failure가 된다.

### 1-5. debounce는 `clock`과 `cancellable`로 구현한다 [필수]

```swift
return .run { [client, clock, query = state.query] send in
  try await clock.sleep(for: .milliseconds(300))
  await send(.searchResponse(Result { try await client.search(query) }))
}
.cancellable(id: CancelID.search, cancelInFlight: true)
```

기다린 뒤의 요청까지 같은 `.run`에 넣는다. 다른 Action으로 나누면 이전 검색이 취소되지 않아 늦게 온 결과가 화면을 덮는다.

### 1-6. 진행 상태는 enum으로 표현한다 [확정]

`isLoading`, `isSaving` 같은 `Bool` 저장 프로퍼티를 두지 않는다. 한 화면에서 여러 작업이 따로 진행되면 작업마다 enum을 하나씩 둔다. 뷰가 쓰기 편하도록 enum에서 계산한 `Bool` computed property는 둘 수 있다. 겹치면 안 되는 요청은 이 상태를 `guard`로 확인한다.

```swift
// Bad
var isLoading = false
var hasFailed = false

// Good
enum LoadStatus: Equatable { case idle, loading, failed }
var loadStatus: LoadStatus = .idle
```

### 1-7. 화면 시작 이벤트는 하는 일에 따라 고른다 [확정]

- 한 번 읽고 끝나는 일: `onAppear`
- 화면이 사라지면 끊어야 하는 구독: `.task`와 `finish()`. `finish()`까지 기다려야 화면이 사라질 때 Effect도 취소된다.
- 앱 복귀와 날짜·시간대 변경은 예외로, 공통 View modifier로 받아 Action 하나를 보낸다.
- `onAppear`는 다른 화면에서 돌아올 때도 불린다. 이미 읽은 내용이 있으면 로딩 화면으로 바꾸지 않고 다시 읽는다.
- 구독은 화면이 가려지면 끊길 수 있다. 다시 시작할 때 현재 값부터 보내게 만든다.

```swift
// Bad
.task { store.send(.appeared) }

// Good
.onAppear { store.send(.appeared) }
.task { await store.send(.task).finish() }
```

### 1-8. 비동기 결과는 `~Response(Result)` Action 하나로 받는다 [확정]

성공과 실패를 다른 Action으로 나누지 않는다. 실패를 `nil`이나 `Bool`로 바꾸지 않는다. 오류 보고와 사용자 문구 변환은 `.failure`를 받은 Reducer에서 한다(U7).

```swift
// Bad
case loaded([Item])
case loadFailed

// Good
case itemsResponse(Result<[Item], Error>)

return .run { [client] send in
  await send(.itemsResponse(Result { try await client.fetchItems() }))
}
```

예외

- 실패할 수 없는 작업은 `Result` 없이 값을 그대로 보낸다.
- 오류가 아닌 "없음"은 옵셔널로 보낸다. 예: 기기에 메일 계정이 없는 경우

오류 보고

- `.failure`를 받은 곳에서 `client.reportError`로 한 번만 보고한다. Client의 `live`에서는 보고하지 않는다.
- 결과를 State에 쓰지 않는 작업은 Effect 안에서 보고한다.
- 로컬 저장 실패도 같다. `saveOrRollback()`은 로그만 남기고 보고하지 않는다.
- Reducer를 거치지 않는 저장은 실패를 받는 쪽에서 보고한다.

`.run`의 `catch:`를 쓰지 않는다. 실패가 `Result`와 `catch:` 두 길로 나뉜다.

새 요청이 이전 요청을 대신하면 `.cancellable(id:cancelInFlight: true)`를 붙인다. 취소된 작업이 보낸 Action은 TCA가 버리므로, 늦게 온 응답을 거르려고 요청 ID를 State에 두지 않는다.

### 1-9. State에는 Domain 타입을 그대로 담는다 [확정]

화면 전용 타입(ViewData)으로 옮겨 담지 않는다. 비율처럼 Domain 값 하나로 계산되는 값은 Domain 타입의 computed property로 둔다.

```swift
// Bad
var images: [ThemeImageViewData] = []

// Good
var books: [VocabBook] = []
```

### 1-10. 조건이 있는 문구는 State, 형식만 바꾸는 문구는 View에서 만든다 [확정]

- 고정된 문구: View
- 값을 정해진 형식에 넣기만 하는 문구: View
- 화면에 하나뿐이고 `if`, `switch`, `?:`에 따라 달라지는 문구: State의 computed property. 테스트에서 조건마다 확인한다.
- 목록의 행과 `store`가 없는 컴포넌트의 문구, 접근성 값: 조건이 있어도 그 뷰에서 만든다.
- Domain 타입의 표시 이름: `DesignSystem/Tokens/<타입>+Title.swift`

```swift
// State
var secondaryTitle: String {
  hasIncorrectWords ? String(localized: "틀린 문제 다시 풀기") : String(localized: "학습 끝내기")
}

// View
Text("\(store.result.correct)개")
```

### 1-11. 알림은 버튼에 Action이 있는지에 따라 만든다 [확정]

- 확인 버튼 하나뿐인 알림: `.notice`
- 버튼에 Action이 있는 알림: 파일 아래 `extension AlertState where Action == ...`

## 2. Action과 기능 간 통신

### 2-1. 자식은 `delegate` Action으로 결과를 알린다 [확정]

부모는 `delegate`만 처리하고, 자식의 내부 Action에는 반응하지 않는다. 예외를 두지 않는다. `.destination(.dismiss)`와 `.path(.popFrom)`은 부모 자신의 Action이라 처리해도 된다.

```swift
// Bad
case .child(.saveTapped):

// Good
case let .child(.delegate(.didSave(item))):
```

### 2-2. 부모는 자식 State를 읽을 수만 있고, 바꿀 때는 자식의 메서드를 쓴다 [확정]

- 읽기: 자식 State의 값을 직접 읽어도 된다.
- 상태만 바꾸기: 자식 State의 `mutating` 메서드를 부른다. 프로퍼티에 직접 대입하지 않는다.
- Effect가 필요한 일: `Effect.send`로 자식에게 Action을 보낸다.
- `Child().reduce(into:action:)` 직접 호출과 `Effect.map`은 쓰지 않는다.

```swift
// Bad
state.path[id: id, case: \.detail]?.toast = "수정되었습니다."

// Good
state.path[id: id, case: \.detail]?.showEditCompleted()

// Good: Effect가 필요할 때
return .send(.child(.refreshRequested))
```

### 2-3. `delegate` 외의 Action 분류는 강제하지 않는다 [제안]

`view`/`internal` 분류는 TCA 2.0의 방식이 확정된 뒤 다시 정한다.

### 2-4. 뷰가 보내는 Action은 일어난 일로 이름 짓는다 [확정]

구독을 시작하는 `task`와 다시 읽는 `refresh`는 예외다.

- 화면이 나타남: `appeared`
- 버튼: `~ButtonTapped` (예: `saveButtonTapped`)
- 셀과 카드: `~Tapped` (예: `wordTapped`)

### 2-5. 바인딩은 값이 바뀔 때 하는 일에 따라 고른다 [확정]

- 값을 저장하기만 하면 `BindableAction`과 `BindingReducer`를 쓴다.
- 바뀔 때 로직이 실행되면 개별 Action을 만들고 `.sending`으로 연결한다.

```swift
// 저장만 한다
TextField("이름", text: $store.name)

// 바뀔 때 로직이 실행된다
Toggle("알림", isOn: $store.isReminderOn.sending(\.reminderToggled))
```

### 2-6. `$store`를 쓰는 뷰만 `@Bindable`로 받는다 [확정]

나머지 뷰는 `let store`로 받는다.

## 3. 성능

### 3-1. 고빈도 Action을 보내지 않는다 [필수]

연속 입력은 View의 `@State`로 받고, 손을 뗄 때 확정한 값만 Action으로 보낸다. 같은 값이 잠시 두 곳에 있으므로 이 경우만 P10의 예외로 둔다. State가 밖에서 바뀔 수 있으면 `onChange`로 `@State`를 맞춘다.

```swift
// Bad
Slider(value: $store.opacity, in: 0...1)

// Good
Slider(
  value: $opacity,
  in: 0...1,
  onEditingChanged: { isEditing in
    if !isEditing { store.send(.opacityChanged(opacity)) }
  }
)
```

### 3-2. computed property로 Store를 scope하지 않는다 [필수]

저장된 자식 State로 바로 scope한다. 앱 루트에 가까울수록 영향이 크다.

### 3-3. 기본은 단일 Store 트리로 한다 [제안]

Instruments로 문제를 확인한 화면만 독립 Store로 분리한다.

## 4. 의존성과 Clean Architecture

### 4-1. 의존성 protocol은 `Sendable`을 채택한다 [필수]

```swift
protocol FetchItemsUseCase: Sendable {
  func execute() async throws -> [Item]
}
```

### 4-2. Reducer는 Feature Client를 거쳐 UseCase를 부른다 [확정]

UseCase를 항상 작성하고(D1), Reducer는 `@DependencyClient`로 만든 Client만 주입받는다(P11). Reducer가 UseCase나 Repository를 직접 주입받지 않는다(A3).

```swift
@Dependency(\.itemListClient) var client
```

### 4-3. 의존성 안에 Store나 Reducer를 넣지 않는다 [필수]

### 4-4. Client는 화면마다 하나 둔다 [확정]

- `Reducer/<이름>Client.swift`에 `@DependencyClient struct <이름>Client`로 만든다.
- Flow와 그 하위 화면은 Client 하나를 함께 쓸 수 있다.
- Client를 받는 프로퍼티 이름은 `client`로 통일한다.
- `viewContext`를 쓰는 저장소를 부르는 클로저에는 `@MainActor @Sendable`을 붙인다.

### 4-5. State를 만들 때 필요한 ID·시각·무작위 값은 `State.init`에서 `@Dependency`로 받는다 [확정]

## 5. 상태 공유

### 5-1. `@Shared`를 쓰지 않는다 [확정]

- 서버·DB·설정 값: Repository에 둔다. `.appStorage`나 `.fileStorage`로 저장하면 Repository를 거치지 않게 된다.
- 화면 사이에 넘기는 값: 자식 State를 만들 때 넘기고, 결과는 `delegate`로 받는다.

## 6. 내비게이션

### 6-1. 이동 형태에 따라 방식을 고른다 [확정]

- 시트와 얕은 이동: tree 기반(`@Presents` + enum `Destination`)
- 알림과 확인 대화상자: `Destination`에 넣지 않고 `@Presents var alert: AlertState<Action.Alert>?`로 따로 둔다. `.alert($store.scope(\.$alert, action: \.alert))`로 연결한다.
- 깊거나 재귀적인 이동: stack 기반(`StackState` + enum `Path`, 탭마다 분리)
- `Path`와 `Destination`은 `@Reducer enum`으로 만들고, `State: Equatable`은 파일 아래 `extension`에 적는다.

### 6-2. enum destination은 case까지 이어 붙여 scope한다 [필수]

destination 전체를 `$` key path로 scope한 뒤 case를 고른다. `scope`와 `Scope`는 `state:` 라벨이 없는 1.26 이후 문법을 쓴다. 8-1의 trait를 켜면 예전 문법은 경고가 난다.

```swift
// Bad
.sheet(item: $store.scope(state: \.destination?.edit, action: \.destination.edit)) {
  EditView(store: $0)
}

// Good
.sheet(item: $store.scope(\.$destination, action: \.destination).edit) {
  EditView(store: $0)
}
```

### 6-3. 화면은 `delegate(.close)`로 닫는다 [확정]

자식이 `@Dependency(\.dismiss)`로 스스로 닫지 않는다. 부모가 `delegate`를 받아 닫는다.

시트를 끌어내리거나 뒤로 스와이프하면 `delegate(.close)`가 오지 않는다. 그래서 이어서 할 일은 닫힘에 묶지 않는다.

- 값이 바뀌어 다시 읽어야 하는 일: 바뀐 때 `delegate(.didSave)`를 보내 처리한다.
- 닫힐 때마다 해야 하는 일: `.destination(.dismiss)`나 `.path(.popFrom)`에서도 처리한다.

### 6-4. 로직이 없는 화면은 Reducer 없이 값으로 띄운다 [확정]

- push: `Path`의 `@ReducerCaseIgnored` case
- 시트: 옵셔널 상태. Reducer가 있는 시트도 띄우는 화면이면 `Destination`의 `@ReducerCaseIgnored` case

### 6-5. 여러 화면을 묶는 기능은 `<이름>FlowFeature`로 짓는다 [확정]

- 화면 하나는 `<이름>Feature`로 짓는다. 앱 루트(`AppFeature`)와 메인(`MainFeature`)은 예외다.
- 화면을 추가하면 그 Flow의 `State.visibleScreen`에도 넣는다. 크래시 보고에 남는 화면 이름이 여기서 나온다.

## 7. 테스트와 Preview

### 7-1. 테스트는 exhaustive를 기본으로 한다 [확정]

단일 기능과 Flow 테스트 모두 기본값(exhaustive)을 쓴다. 확인하려는 것과 상관없는 변화까지 적어야 하거나 응답 순서가 정해지지 않는 테스트만 `store.exhaustivity = .off`로 끈다. 순서가 정해지지 않으면 `waitUntil`을 함께 쓴다.

### 7-2. 의존성은 `withDependencies`로 교체한다 [필수]

Client의 클로저를 바꾼다. UseCase용 Mock은 만들지 않는다(D13).

```swift
let store = TestStore(initialState: ItemList.State()) {
  ItemList()
} withDependencies: {
  $0.itemListClient.fetchItems = { [] }
}
```

### 7-3. 받은 Action은 key path로 확인하고 `finish()`로 마친다 [확정]

- Reducer 테스트는 `<이름>FeatureTests`에 쓴다.
- 끝나지 않는 구독이나 일부러 멈춰 둔 요청이 남는 테스트만 `skipInFlightEffects()`를 쓴다.

```swift
await store.receive(\.itemsResponse.success)
await store.receive(\.delegate.openItem, id)
await store.finish()
```

### 7-4. 화면 `#Preview`는 `withDependencies`로 보여 줄 값을 넣는다 [확정]

넣지 않은 클로저는 호출될 때 실패를 보고한다.

## 8. 버전과 폐기된 API

### 8-1. `ComposableArchitecture2Deprecations` trait를 항상 켠다 [필수]

`ComposableArchitecture2DeprecationOverloads`는 컴파일 시간을 늘릴 수 있으므로 이전 작업 중에만 켠다. 이 프로젝트에는 `Package.swift`가 없으므로 Xcode 프로젝트 설정에서 켠다(Xcode 26.4 이상). `Package.swift`를 쓰게 되면 아래처럼 적는다.

```swift
.package(
  url: "https://github.com/pointfreeco/swift-composable-architecture",
  from: "1.27.1",
  traits: ["ComposableArchitecture2Deprecations"]
)
```

### 8-2. 다음 API를 쓰지 않는다 [필수]

- `ViewStore`, `WithViewStore` 계열: `@ObservableState`로 대체
- `@BindingState`, `BindingViewState`, `BindingViewStore`: `@ObservableState`로 대체
- `TaskResult`: `Result`로 대체
- `AnyCasePath` API: `@CasePathable` key path로 대체
- `Store.withState`: `@ObservableState`로 대체
- `Reducer.reduce` 직접 호출: `Effect.send`로 대체. 컴파일러가 경고하지 않으므로 리뷰에서 확인한다.
- enum state용 `Scope`: `@Reducer enum` 또는 `ifCaseLet`으로 대체
- `scope(state:action:)`, `Scope(state:action:)`: `scope(_:action:)`, `Scope(_:action:)`로 대체
- `Effect.debounce`, `Effect.throttle`: `.run` 안의 `clock`으로 대체
- `Effect.animation`, `Effect.transaction`: `.run` 안의 `send(_:animation:)`, `send(_:transaction:)`으로 대체
- `Effect.map`, `Effect.concatenate`: `.run` 안에서 직접 구성
- `store.send(_:animation:)`, `store.send(_:transaction:)`: `withAnimation`, `withTransaction` 안의 `store.send`로 대체
- reducer를 만들어 돌려주는 예전 `onChange`: `Effect`를 바로 돌려주는 `onChange`로 대체
- `StorePublisher`: `observe`로 대체. `Observations`는 iOS 26부터라 쓸 수 없다.

### 8-3. TCA 버전은 `Up to Next Major`로 지정한다 [확정]

### 8-4. Default Actor Isolation을 지정하지 않는다 [확정]

메인에서 실행해야 하는 타입과 클로저에만 `@MainActor`를 붙인다.

## 9. 도구가 검사하는 규칙

| 규칙 | 도구 | 설정 |
|---|---|---|
| `Action`에 `Equatable`을 붙이지 않는다 | SwiftLint | `tca_action_equatable` |
| `Delegate`는 `@CasePathable enum Delegate: Equatable`로 선언한다 | SwiftLint | `tca_delegate_conformance` |
| `CancelID`는 `private enum`으로 둔다 | SwiftLint | `tca_private_cancel_id` |
| `.run`의 `catch:`를 쓰지 않는다 (1-8) | SwiftLint | `tca_run_catch` |
| `Reducer/`에서 `Date()`·`UUID()`·`Task.sleep`·무작위 함수를 직접 부르지 않는다 | SwiftLint | `tca_uncontrolled_dependency` |
| `.task`에서 액션을 보내면 `finish()`까지 기다린다 (1-7) | SwiftLint | `tca_task_without_finish` |
| 진행 상태를 `Bool`로 두지 않는다 (1-6) | SwiftLint | `tca_bool_progress` |
| `~ViewData` 타입을 만들지 않고 State에 Domain 타입을 담는다 (1-9) | SwiftLint | `tca_view_data` |
| 부모가 자식 State에 직접 대입하지 않는다 (2-2) | SwiftLint | `tca_child_state_write` |
| `$store`를 쓰는 뷰만 `@Bindable`로 받는다 (2-6) | SwiftLint | `tca_unused_bindable` |
| 연속 입력을 그대로 Action으로 보내지 않는다 (3-1) | SwiftLint | `tca_high_frequency_action` |
| computed property로 Store를 scope하지 않는다 (3-2) | SwiftLint | `tca_computed_scope` |
| Client 안에 Store나 Reducer를 넣지 않는다 (4-3) | SwiftLint | `tca_store_in_client` |
| Client를 받는 프로퍼티 이름은 `client`다 (4-4) | SwiftLint | `tca_client_name` |
| `@Shared`를 쓰지 않는다 (5-1) | SwiftLint | `tca_shared` |
| 알림을 `Destination`에 넣지 않는다 (6-1) | SwiftLint | `tca_alert_in_destination` |
| 화면이 `dismiss`로 스스로 닫지 않는다 (6-3) | SwiftLint | `tca_self_dismiss` |
| 자식 Reducer의 `reduce`를 직접 부르지 않는다 (8-2) | SwiftLint | `tca_direct_reduce` |
| 여러 줄짜리 `case` 뒤에 빈 줄을 둔다 | SwiftFormat | `blankLineAfterSwitchCase` |

- SwiftLint의 `tca_*` 규칙은 모두 error라 위반하면 빌드가 실패한다.
- 다음 규칙은 일부만 잡으므로 나머지는 리뷰에서 확인한다.
  - `tca_bool_progress`: `isLoading`, `isSaving`처럼 규칙에 적힌 단어가 든 이름
  - `tca_child_state_write`: `state.path[...]`를 거친 대입
- `WithViewStore`는 `swiftui_legacy_observation`이 잡는다. `IfLetStore`, `ForEachStore`, `TaskResult` 같은 예전 API는 컴파일러가 경고하므로 규칙을 따로 두지 않는다.

## 10. 논의가 필요한 항목

- [ ] Action을 `delegate` 외에 더 나눌지
- [ ] 독립 Store로 분리하는 성능 기준
- [ ] 모듈 단위 (Tuist를 적용할 때 정한다)
- [ ] TCA 2.0 이전 시점

## 11. 원문에서 고친 것

| 규칙 | 고친 내용 | 이유 |
|---|---|---|
| 1-2, 7-2 | 예시의 UseCase 호출을 Client 호출로 바꿨다. | P11, D13 |
| 2-2 | 자식 State를 읽는 것은 허용하고 직접 대입은 막는다는 내용을 더했다. | 원문에는 읽기와 직접 대입에 대한 기준이 없었다. |
| 4-2 | "Reducer는 UseCase만 주입받는다"를 "Feature Client를 거쳐 UseCase를 부른다"로 바꿨다. | P11 |
| 5-1, 5-2 | `@Shared` 사용법을 "`@Shared`를 쓰지 않는다" 하나로 바꿨다. | 앱에서 쓰는 곳이 없고, 저장에 쓰면 Repository를 거치지 않는다. |
| 6-2, 8-2 | `scope(state:action:)`을 `scope(_:action:)`로 바꿨다. | 8-1의 trait를 켜면 원문의 Good 예시도 경고가 난다. |
| 7-1 | 통합·내비게이션 테스트도 exhaustive를 기본으로 바꿨다. | 지금 Flow 테스트가 모두 exhaustive이고, 공식 문서도 끄는 것을 필수로 하지 않는다. |
| 8-1 | 켜는 위치를 Xcode 프로젝트 설정으로 적었다. | 프로젝트에 `Package.swift`가 없다. |
| 논의가 필요한 항목 | `liveValue` 위치, `@Shared` 키, Default Actor Isolation을 뺐다. | 각각 P8, 5-1, 8-4에서 정했다. |

원문에 없던 규칙(1-6부터 1-11까지, 2-4부터 2-6까지, 4-4, 4-5, 6-3부터 6-5까지, 7-3, 7-4, 8-3, 8-4)과 9절은 기존 코드의 방식과 이전 초안(`docs/tca-style.md`, 지금은 삭제)을 바탕으로 정했다.

## 12. 규칙에 맞춰 고칠 기존 코드

- 1-6: 진행 상태를 `Bool`로 두는 12곳(AddVocab, ExploreVocab, Library, OnboardingInterest, OnboardingPetName, Pet, PhotoTheme 2곳, QuizFlow, SearchTheme 2곳, VocabBookDetail)을 enum으로 바꾼다. Calendar와 StudyStats의 `loading(UUID)`에서는 요청 ID를 뺀다(1-8).
- 1-7: App, Calendar, StudyStats 화면의 `.task { store.send(...) }`를 `onAppear`로 바꾼다.
- 1-8: Calendar, StudyStats, PhotoTheme의 사진 읽기, Pet의 날씨, Setting의 알림 설정을 `~Response(Result)`로 바꾼다. PhotoTheme가 지원하지 않는 사진 형식을 오류로 보고하지 않는 동작은 유지한다. `saveOrRollback()`의 보고를 지우고, `CrashReportPolicy`가 `DomainError`에 담긴 원래 에러로 판단하게 한다(U7).
- 1-9: `ThemeImageViewData`를 없애고 State에 Domain 타입을 담는다. 내용은 도메인 값인데 이름이 화면용인 `PetDisplayInfo`, `VocabDisplayInfo`, `VocabBookCardInfo`는 Domain에 두고 이름을 바꾼다.
- 1-10
  - State로 옮긴다: Calendar의 "오늘은 아직 / 이날은 학습 기록이 없어요", SearchTheme의 "시작하기 / 수정하기"
  - View로 옮긴다: CompleteQuiz의 `scoreText`, `correctCountText`, `incorrectCountText`, `experienceText`, Quiz의 `progressTitle`. 이 문구를 확인하는 테스트도 지운다.
- 2-1: `QuizFlow`의 "학습 중단" 알림을 `Quiz`의 `alert` 하나로 합치고, `stopAlert`와 자식의 알림을 보고 `stopAlert`를 닫는 코드를 지운다. 떠 있는 알림이 "저장 실패"로 바뀔 때 제대로 다시 뜨는지 시뮬레이터에서 확인한다.
- 2-2: `LibraryFlow`가 상세 화면의 `toast`에 직접 대입하는 것을 `mutating` 메서드 호출로 바꾼다.
- 2-4: 버튼인데 이름이 `~Tapped`인 Action을 찾아 `~ButtonTapped`로 바꾼다.
- 2-5: PhotoTheme의 `pickedItem`, Setting의 `isReminderOn`과 `appearanceMode`를 개별 Action으로 바꾼다.
- 6-2, 8-2: `scope(state:action:)` 31곳, `Scope(state:action:)` 7곳, `Effect.concatenate` 2곳, `store.send(_:animation:)` 1곳(Calendar)을 바꾼다.

## 13. 출처

- [Migrating to 1.25](https://github.com/pointfreeco/swift-composable-architecture/blob/1.27.1/Sources/ComposableArchitecture/Documentation.docc/Articles/MigrationGuides/MigratingTo1.25.md): 1-4, 1-5, 2-2, 6-2, 8-1, 8-2
- [TCA 1.26.0 릴리스 노트](https://github.com/pointfreeco/swift-composable-architecture/releases/tag/1.26.0): 6-2, 8-2
- [TCA 1.24.0 릴리스 노트](https://newreleases.io/project/github/pointfreeco/swift-composable-architecture/release/1.24.0): 8-2
- [Performance](https://github.com/pointfreeco/swift-composable-architecture/blob/1.27.1/Sources/ComposableArchitecture/Documentation.docc/Articles/Performance.md): 1-1, 1-3, 3-1, 3-2
- [Adopting Swift concurrency](https://github.com/pointfreeco/swift-composable-architecture/blob/1.27.1/Sources/ComposableArchitecture/Documentation.docc/Articles/SwiftConcurrency.md): 1-2, 4-1
- [Sharing state](https://github.com/pointfreeco/swift-composable-architecture/blob/1.27.1/Sources/ComposableArchitecture/Documentation.docc/Articles/SharingState.md): 5-1
- [Discussion #1898, mbrandonw 답변](https://github.com/pointfreeco/swift-composable-architecture/discussions/1898): 4-3
- [tree와 stack 내비게이션 비교, Point-Free](https://www.pointfree.co/clips/e230827fe8c487d1264db97af7e4ac5a): 6-1
- [Testing](https://github.com/pointfreeco/swift-composable-architecture/blob/1.27.1/Sources/ComposableArchitecture/Documentation.docc/Articles/TestingTCA.md): 7-1
- [ComposableArchitecture 2.0 베타 프리뷰](https://www.pointfree.co/blog/posts/206-beta-preview-composablearchitecture-2-0): 2-1, 2-3
- [채널톡, TCA 도입 문제와 해결법](https://tech.channel.io/kr/articles/0c323cbe): 2-3, 3-3
