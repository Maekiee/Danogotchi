# SwiftUI 작성 규칙

SwiftUI 뷰를 쓸 때 따르는 규칙을 정리한다. 도구가 검사하는 규칙은 표로만 적고, 도구로 검사하기 어려운 규칙은 "리뷰에서 확인하는 규칙"에 풀어 적는다. 화면 상태는 `@Reducer`의 `@ObservableState`에 두는 것을 전제로 한다.

## 도구가 검사하는 규칙

| 규칙 | 도구 | 설정 |
|---|---|---|
| 뷰 조각을 `private var`·`private func`로 나누지 않는다 | SwiftLint | `swiftui_view_helper` |
| `Binding(get:set:)`를 쓰지 않는다 | SwiftLint | `swiftui_closure_binding` |
| `ObservableObject`·`@Published`·`@StateObject`·`@ObservedObject`·`@EnvironmentObject`·`WithViewStore`를 쓰지 않는다 | SwiftLint | `swiftui_legacy_observation` |
| 조건부 `.if` modifier를 만들지 않는다 | SwiftLint | `swiftui_conditional_modifier` |
| `ForEach`에서 인덱스(`.indices`, `\.offset`)를 id로 쓰지 않는다 | SwiftLint | `swiftui_index_identity` |
| `@State`는 `private`으로 둔다 | SwiftLint | `private_swiftui_state` |
| `@ViewBuilder` 대신 `@ContentBuilder`를 쓰고, 없어도 되는 빌더 속성은 지운다 | SwiftFormat | `contentBuilder`, `--prefer-content-builder true` |
| 내용을 감싸기만 하는 `Group`을 지운다 | SwiftFormat | `redundantSwiftUIGroup` |
| `else { EmptyView() }`를 지운다 | SwiftFormat | `redundantEmptyView` |
| 환경 값은 `@Entry`로 선언한다 | SwiftFormat | `environmentEntry` |
| `private extension` 대신 선언마다 접근 제어를 적는다 | SwiftFormat | `--extension-acl on-declarations` |
| computed property의 속성은 윗줄, 저장 프로퍼티의 속성은 같은 줄에 쓴다 | SwiftFormat | `--computed-var-attributes prev-line`, `--stored-var-attributes same-line` |

- SwiftLint의 `swiftui_view_helper`·`swiftui_closure_binding`·`swiftui_index_identity`는 기존 코드에 위반이 남아 있어 warning이다. 기존 코드를 고친 뒤 error로 올린다.
- `swiftui_view_helper`의 예외는 같은 body 안에서 두세 번 재사용하고 따로 무효화될 일이 없는 작은 조각이다. `// swiftlint:disable:next swiftui_view_helper - <이유>`를 붙인다.
- `swiftui_view_helper`는 `private`이 붙은 선언만 잡는다. 접근 제어 없이 뷰 조각을 나눈 경우는 리뷰에서 확인한다.

## 리뷰에서 확인하는 규칙

### 뷰 분리

- 헤더, 리스트, 푸터처럼 구분되는 섹션은 각각 `View` struct로 선언한다. body가 길어서 나누는 경우도 같다.
- 의존하는 값이 다르면 크기와 상관없이 나눈다.
- `init`에서는 입력을 저장 프로퍼티에 복사하는 일만 한다. 디코딩, 파일 접근, 날짜 포맷, 큰 할당을 넣지 않는다.
- 한 화면에서만 쓰는 struct를 뷰 파일의 `private` 타입으로 둘지, `Components/`의 파일로 둘지는 정하지 않았다.

### 데이터 전달

- 같은 Feature 안의 섹션 struct는 `store`를 받아 필요한 필드를 직접 읽는다. 부모가 `store.x`를 읽어 넘기면 부모 body도 `x`에 의존한다.
- 재사용 컴포넌트(`DesignSystem`, 여러 화면이 쓰는 `Components`)는 `store`가 아니라 값을 받는다.
- 값 타입 입력은 엔티티 전체가 아니라 뷰가 실제로 쓰는 필드만 받는다.
- 큰 값은 State에 두고 뷰 트리로 흘리지 않는다.
- row에는 요소를 직접 넘긴다. 자식 Feature가 있는 리스트는 `store.scope`로 만든 자식 store를 넘긴다. row가 인덱스로 컬렉션을 다시 조회하지 않는다.

### 상태와 모델

- 화면 상태는 `@Reducer`의 `@ObservableState`에 둔다. `@State`는 시트 표시 여부처럼 그 뷰 안에서만 쓰는 UI 상태에만 쓴다.
- State와 그 프로퍼티 타입은 `Equatable`로 둔다.
- 일반 입력 프로퍼티는 `internal`로 두고 자동 생성 `init`을 쓴다.
- Feature 밖의 `@Observable` 클래스에는 `@MainActor`를 붙인다. 프로젝트 기본 격리가 MainActor가 아니기 때문이다.
- store 상태가 바뀔 때의 반응은 `onChange`가 아니라 reducer에서 처리한다.
- `scenePhase`처럼 렌더링에는 쓰지 않고 `onChange`에서만 읽는 환경 값은, body가 무거운 뷰라면 `ViewModifier`로 빼낸다.
- 리포지토리와 유스케이스는 Environment가 아니라 `@Dependency`로 주입한다.

### Group

- 뷰 하나만 감싼 `Group`을 쓰지 않는다. SwiftFormat이 지우지 못하는 경우(modifier가 붙은 경우)는 리뷰에서 확인한다.
- `Group`은 형제 뷰 여러 개나 `if`/`else` 양쪽에 같은 modifier를 적용할 때만 쓴다.

### modifier와 스타일

- 조건에 따라 modifier를 붙였다 떼지 않는다. modifier 인자에 삼항 연산자를 쓴다.
- 여러 곳에서 반복되는 modifier 묶음은 커스텀 `ViewModifier`로 만든다.
- 컨트롤을 감싼 커스텀 뷰 대신 `ButtonStyle` 같은 Style 프로토콜을 쓴다.

### 리스트

- row의 최상위에서 `switch`로 분기하지 않는다. 컨테이너 하나로 감싸 단일 루트 뷰로 만든다.
- 스켈레톤처럼 요소가 고정된 `ForEach(0..<n)`은 인덱스 id 규칙의 대상이 아니다.

### 선언 형식

- `@State`, `@Environment`, `@Binding`은 한데 모으고 종류별로 묶는다.
