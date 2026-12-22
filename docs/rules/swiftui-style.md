# SwiftUI 작성 규칙

SwiftUI 뷰를 쓸 때 따르는 규칙을 정리한다. 도구가 검사하는 규칙은 표에 적고, 도구가 잡지 못하거나 일부만 잡는 규칙은 "리뷰에서 확인하는 규칙"에 풀어 적는다. 화면 상태는 `@Reducer`의 `@ObservableState`에 두는 것을 전제로 한다.

뷰와 Reducer가 맞닿는 다음 규칙은 `tca-rules.md`를 따른다.

- 화면 시작 이벤트(`onAppear`, `.task`): 1-7
- 문구를 만드는 위치(State, View): 1-10
- 바인딩과 `@Bindable`: 2-5, 2-6
- 드래그처럼 연속으로 들어오는 입력: 3-1

## 도구가 검사하는 규칙

| 규칙 | 도구 | 설정 |
|---|---|---|
| 뷰 조각을 `private var`·`private func`로 나누지 않는다 | SwiftLint | `swiftui_view_helper` |
| `Binding(get:set:)`를 쓰지 않는다 | SwiftLint | `swiftui_closure_binding` |
| `ObservableObject`·`@Published`·`@StateObject`·`@ObservedObject`·`@EnvironmentObject`·`WithViewStore`를 쓰지 않는다 | SwiftLint | `swiftui_legacy_observation` |
| 조건부 `.if` modifier를 만들지 않는다 | SwiftLint | `swiftui_conditional_modifier` |
| `ForEach`에서 인덱스(`.indices`, `\.offset`)를 id로 쓰지 않는다 | SwiftLint | `swiftui_index_identity` |
| `foregroundColor`·`cornerRadius`·`NavigationView`·`Text + Text`처럼 컴파일러가 경고하지 않는 예전 API를 쓰지 않는다 | SwiftLint | `swiftui_legacy_modifier` |
| `#Preview`는 `#if DEBUG` 안에 둔다 | SwiftLint | `swiftui_preview_debug_only` |
| 화면에서 `.onReceive`를 쓰지 않는다 | SwiftLint | `swiftui_on_receive` |
| `body` 안에서 로그를 남기거나 값을 바꾸지 않는다 | SwiftLint | `swiftui_body_side_effect` |
| 화면 body에 `#available` 분기를 쓰지 않는다 | SwiftLint | `swiftui_available_in_view` |
| 색은 `AppColor`만 쓴다 | SwiftLint | `swiftui_system_color` |
| 토큰이 있는 여백·간격·모서리 값은 숫자로 쓰지 않는다 | SwiftLint | `swiftui_token_literal` |
| 글자에는 `AppFont`만 쓴다 | SwiftLint | `swiftui_text_system_font` |
| 컴포넌트는 문구를 `LocalizedStringKey`로 받지 않는다 | SwiftLint | `swiftui_localized_string_key` |
| 고정된 문구를 넘길 때는 `String(localized:)`를 쓴다 | SwiftLint | `swiftui_unlocalized_argument` |
| `accessibilityIdentifier`는 `화면.요소` 형식으로 짓는다 | SwiftLint | `swiftui_accessibility_identifier` |
| Feature 밖의 `@Observable` 클래스에는 `@MainActor`를 붙인다 | SwiftLint | `observable_main_actor` |
| `@State`는 `private`으로 둔다 | SwiftLint | `private_swiftui_state` (warning) |
| 뜻이 있는 이미지에는 `accessibilityLabel`을, 장식 이미지에는 `accessibilityHidden(true)`를 붙인다 | SwiftLint | `accessibility_label_for_image` (warning) |
| 뷰의 입력 프로퍼티는 `internal`로 두고 자동 생성 `init`을 쓴다 | SwiftFormat | `--prefer-synthesized-init-for-internal-structs View,ViewModifier,ButtonStyle` |
| `@ViewBuilder` 대신 `@ContentBuilder`를 쓰고, 없어도 되는 빌더 속성은 지운다 | SwiftFormat | `contentBuilder`, `--prefer-content-builder true` |
| 내용을 감싸기만 하는 `Group`을 지운다 | SwiftFormat | `redundantSwiftUIGroup` |
| `else { EmptyView() }`를 지운다 | SwiftFormat | `redundantEmptyView` |
| 환경 값은 `@Entry`로 선언한다 | SwiftFormat | `environmentEntry` |
| `private extension` 대신 선언마다 접근 제어를 적는다 | SwiftFormat | `--extension-acl on-declarations` |
| computed property의 속성은 윗줄, 저장 프로퍼티의 속성은 같은 줄에 쓴다 | SwiftFormat | `--computed-var-attributes prev-line`, `--stored-var-attributes same-line` |

- SwiftLint의 `swiftui_*` 규칙은 모두 error라 위반하면 빌드가 실패한다.
- `swiftui_view_helper`의 예외는 같은 body 안에서 두세 번 재사용하고 따로 무효화될 일이 없는 작은 조각이다. `// swiftlint:disable:next swiftui_view_helper - <이유>`를 붙인다.
- `swiftui_index_identity`의 예외는 고정 열, 선택지 번호처럼 자리가 곧 식별자인 경우다. `// swiftlint:disable:next swiftui_index_identity - <이유>`를 붙인다.
- `swiftui_closure_binding`의 예외는 `store` 없이 값과 클로저만 받는 컴포넌트다. `// swiftlint:disable:next swiftui_closure_binding - <이유>`를 붙인다.
- `swiftui_system_color`와 `swiftui_unlocalized_argument`는 `#if DEBUG`로 감싼 `#Preview` 안을 잡지 않는다.
- 다음 규칙은 일부만 잡으므로 나머지는 리뷰에서 확인한다.
  - `swiftui_body_side_effect`: `let _ =`로 쓴 줄
  - `swiftui_text_system_font`: `Text(...)` 바로 뒤의 `.font(.…)`
  - `swiftui_unlocalized_argument`: `title:`, `message:`, `~Text:` 같은 인자에 바로 쓴 한글
  - `swiftui_token_literal`: 규칙에 적힌 숫자. 토큰을 추가하면 `.swiftlint.yml`의 숫자 목록에도 넣는다.
- SwiftFormat의 `privateSwiftUIDynamicProperties`는 켜지 않는다. `@Bindable var store`까지 `private`으로 바꿔 화면을 만들 수 없게 된다.
- `swiftui_view_helper`는 `private`·`fileprivate`이 붙은 선언만 잡는다. 접근 제어 없이 뷰 조각을 나눈 경우는 리뷰에서 확인한다.

## 리뷰에서 확인하는 규칙

### 화면 단위

- 상세 화면(DetailView)도 독립된 Feature로 보고 `Feature/` 아래에 자기 디렉토리를 둔다. 진입하는 화면의 `View/`에 함께 두지 않는다.
- 예: `CalendarWordDetailView`는 `Feature/Calendar/View/`가 아니라 `Feature/CalendarDetail/View/CalendarWordDetailView.swift`에 둔다. 그 화면만 쓰는 컴포넌트도 함께 옮긴다.
- reducer가 없는 화면도 같다. 디렉토리 안의 구성은 다른 Feature처럼 `View/`, `Components/`, `Reducer/`를 쓴다.

### 뷰 분리

- body가 길다는 이유만으로 컴포넌트를 나누지 않는다.
- 한 화면에서만 반복되는 UI는 그 Feature의 `Components/`에 둔다.
- 두 개 이상의 화면이 쓰는 UI는 `DesignSystem/Components/`에 공통 컴포넌트로 둔다. 여러 화면이 쓰는 `ViewModifier`와 `extension View`도 같다.
- 입력 글자, 진행률, 재생 상태처럼 자주 바뀌는 값을 읽는 부분은 크기와 상관없이 나눈다. 가끔 바뀌는 값은 한 body에서 함께 읽어도 된다.
- `init`에서는 입력을 저장 프로퍼티에 복사하는 일만 한다. 디코딩, 파일 접근, 날짜 포맷, 큰 할당을 넣지 않는다.
- 컴포넌트는 struct마다 파일 하나로 둔다. 그 파일 안에서만 쓰는 보조 타입(라벨 모양, `ButtonStyle`, `ViewModifier`)은 같은 파일의 `private` 타입으로 둔다.
- 한 body 안에서만 두세 번 쓰는 조각은 그 body의 지역 `let`으로 둘 수 있다.

### 데이터 전달

- 같은 Feature 안의 섹션 struct는 `store`를 받아 필요한 필드를 직접 읽는다. 부모가 `store.x`를 읽어 넘기면 부모 body도 `x`에 의존한다.
- 부모가 옵셔널을 풀어 분기하느라 이미 읽은 값은 `store`와 함께 넘겨도 된다.
- 공통 컴포넌트(`DesignSystem/Components/`)는 `store`가 아니라 값을 받는다.
- 목록의 행은 요소 하나를 통째로 받는다. 인덱스를 받아 컬렉션을 다시 조회하지 않는다.
- 그 밖에 값을 받는 뷰는 엔티티 전체가 아니라 실제로 쓰는 필드만 받는다.
- 이미지·`Data` 같은 큰 값은 뷰 입력으로 여러 단계 넘기지 않는다. reducer가 그 값을 쓰면 State에, 그리기만 하면 그리는 뷰의 `@State`에 둔다.

### 상태와 모델

- 화면 상태는 `@Reducer`의 `@ObservableState`에 둔다.
- `@State`는 스크롤 위치, 차트 선택 값, 드래그 중인 값처럼 reducer가 알 필요 없는 UI 상태에만 쓴다. 시트·알림 표시 여부는 State에 두고 `$store.x`나 `$store.scope`로 연결한다.
- State와 그 프로퍼티 타입은 `Equatable`로 둔다.
- 일반 입력 프로퍼티는 `internal`로 두고 자동 생성 `init`을 쓴다.
- Feature 밖의 `@Observable` 클래스에는 `@MainActor`를 붙인다. 프로젝트 기본 격리가 MainActor가 아니기 때문이다.
- store 상태가 바뀔 때 상태를 바꾸거나 effect를 실행하는 일은 뷰의 `onChange`가 아니라 reducer에서 처리한다. `ScrollViewProxy`, 포커스, 드래그용 `@State` 맞추기처럼 뷰만 할 수 있는 반응은 뷰에 둔다.
- 렌더링에는 쓰지 않고 `onChange`에서만 읽는 환경 값은, body가 무거운 뷰라면 `ViewModifier`로 빼낸다.
- 뷰는 의존성을 주입받지 않는다. reducer가 `@Dependency`로 Feature의 `*Client`를 받는다.

### 부수 효과

- `body` 안에서 로그를 남기거나 값을 바꾸지 않는다. `body`는 몇 번 불릴지 정해져 있지 않다.
- 화면 이름은 `AppView`가 `visibleScreen`으로 남긴다(`tca-rules.md` 6-5). 그 밖의 로그 한 줄은 `onAppear`에서 `CrashReporter`로 바로 남길 수 있다. 로그만을 위한 Action은 만들지 않는다.
- 앱 복귀와 날짜·시간대 변경은 공통 modifier로 받아 Action 하나를 보낸다. 화면마다 `.onReceive`를 쓰지 않는다.
- 그리기만 하는 이미지는 뷰가 `Util`의 `RemoteImageLoader`, `ImageDecoder`로 직접 읽는다. Client를 거치지 않는다.
- 이미지는 `.task(id:)`로 읽고, `@State`에 넣기 전에 `Task.isCancelled`를 확인한다.

### Group

- 뷰 하나만 감싼 `Group`을 쓰지 않는다. SwiftFormat이 지우지 못하는 경우(modifier가 붙은 경우)는 리뷰에서 확인한다.
- `Group`은 형제 뷰 여러 개나 `if`/`else` 양쪽에 같은 modifier를 적용할 때만 쓴다.

### modifier와 스타일

- 조건에 따라 modifier를 붙였다 떼지 않는다. modifier 인자에 삼항 연산자를 쓴다.
- 여러 곳에서 반복되는 modifier 묶음은 커스텀 `ViewModifier`로 만든다.
- 컨트롤을 감싼 커스텀 뷰 대신 `ButtonStyle` 같은 Style 프로토콜을 쓴다.
- `#available` 분기는 `ViewModifier`나 `extension View` 안에 둔다. 화면 body에 쓰지 않는다.

### 색, 글꼴, 크기

- 색은 `AppColor`만 쓴다. `Color.black`, `.white`, `Color.primary` 같은 시스템 색을 직접 쓰지 않는다.
- `AppColor.black`과 `AppColor.white`는 다크 모드에서도 바뀌지 않는 배경(파스텔 카드, 사진) 위에서만 쓴다. 그 밖에는 `textPrimary` 같은 의미 토큰을 쓴다.
- 글자에는 `AppFont`만 쓴다. SF Symbol에는 `.font(.system(size:))`와 `.font(.title3)` 같은 시스템 글꼴을 쓸 수 있다.
- 여백, 간격, 모서리에는 `AppSpacing`과 `AppRadius`를 쓴다. 토큰에 없는 값을 두 파일 이상에서 쓰면 토큰을 추가하고, 한 파일에서만 쓰면 숫자로 둔다.
- `frame`의 크기는 숫자로 쓸 수 있다.

### 문구

- 컴포넌트는 문구를 `String`으로 받는다. `LocalizedStringKey`로 받지 않는다.
- 고정된 문구를 넘길 때는 `String(localized:)`를 쓴다. 빠뜨려도 컴파일되고 번역만 되지 않으므로 린트가 못 잡는 인자는 리뷰에서 확인한다.
- 한 문장 안에서 글자 모양이 다르면 `Text("\(Text(word).bold()) \(Text(meaning))")`처럼 보간한다.
- 숫자와 단위처럼 줄이 바뀌지 않는 짧은 조합만 `HStack(alignment: .firstTextBaseline, spacing: 0)`을 쓴다.

### 접근성

- 아이콘만 보이는 버튼에는 이름을 준다. `Button("닫기", systemImage: "xmark")`나 `Label`처럼 제목이 있는 형태를 먼저 쓰고, 그럴 수 없으면 `accessibilityLabel`을 붙인다.
- 누를 수 있는 영역은 가로와 세로 모두 44 이상으로 둔다. 그림이 작으면 그림은 그대로 두고 영역만 넓힌다.
- 토스트처럼 저절로 사라지는 문구는 `AccessibilityNotification.Announcement`로도 알린다.
- `accessibilityIdentifier`는 `화면.요소` 형식으로 짓는다. 예: `addVocab.word`

### 애니메이션

- 위치나 크기가 움직이는 애니메이션과 반복 재생은 `accessibilityReduceMotion`이 켜져 있으면 멈춘다. 반복 재생은 첫 장면만 보여 준다.
- 투명도만 바뀌는 전환은 설정과 상관없이 둔다.

### Preview

- 화면과 `DesignSystem/Components/`의 뷰에는 `#Preview`를 둔다. Preview만 모은 파일에 두어도 된다.
- 보여 줄 Entity 값은 `Danogotchi/Testing/`의 예시 값을 쓴다(D10).
- 다른 화면을 담기만 하는 뷰(`*FlowView`, `AppView`, `MainView`)와 Feature의 `Components/`에는 두지 않아도 된다.

### 리스트

- row의 최상위에서 `switch`로 분기하지 않는다. 컨테이너 하나로 감싸 단일 루트 뷰로 만든다.
- 스켈레톤처럼 개수가 숫자 리터럴로 고정된 `ForEach(0..<3)`은 인덱스 id 규칙의 대상이 아니다. 상한이 리터럴이 아니면 린트가 잡는다.

### 선언 형식

- `@State`, `@Environment`, `@Binding`은 한데 모으고 종류별로 묶는다.

## 규칙에 맞춰 고칠 기존 코드

- 뷰 분리
  - `CalendarHeading`·`StudyStatsHeading`, `CalendarSelection`·`StudyStatsSelection`을 하나씩으로 합쳐 `DesignSystem/Components/`로 옮긴다.
  - `Feature/Common`의 `View+OnSceneActive`, `View+MinimalBackButton`, `WordAccuracyCard+VocabStats`, `EnvironmentValues+ScreenPixelSize`를 `DesignSystem/Components/`로, `PartOfSpeech+Title`을 `DesignSystem/Tokens/`로 옮긴다.
- 부수 효과
  - `PetSpriteView`와 `WeatherSpriteView`의 `body` 안 로그를 `body` 밖으로 옮긴다.
  - `CalendarView`와 `StudyStatsView`의 `.onReceive`를 공통 modifier 하나로 바꾼다.
- 색, 글꼴, 크기
  - 여러 파일이 쓰는 값으로 `space6`, `space18`, `radius30`을 추가하고 숫자를 바꾼다. 토큰이 이미 있는 2와 20도 바꾼다.
  - 직접 쓴 `.white`, `.black`, `Color.black`, `Color.primary`를 `AppColor`로 바꾼다.
  - `AppColor`의 "컴포넌트는 이 레이어만 사용" 주석을 이 규칙에 맞춘다.
- 문구
  - `StudyStatsChartSection`, `StudyStatsSummary`, `WordAccuracyCard`, `WordAccuracyCard+VocabStats`가 `String`을 받게 한다.
  - `CalendarWordCard`의 `Text + Text`를 `HStack`으로 바꾼다.
- 접근성
  - 이름이 없는 버튼 6개에 이름을 준다: `ExploreVocabView`의 원형 버튼 4개, `VocabBookDetailView`의 추가, `VocabBookDetailCard`의 더보기
  - 누를 수 있는 영역을 44로 넓힌다: `VocabBookDetailCard`의 더보기와 저장, `CardBlurView`의 저장과 발음, `VocabTopicCard`의 화살표
  - `ToastModifier`가 문구를 음성으로도 알리게 한다.
- 애니메이션: `SpriteSheetView`와 `CustomProgressView`가 동작 줄이기 설정을 따르게 한다.
- Preview
  - 화면: `CalendarWordDetailView`, `ExploreVocabView`, `StudyStatsWordListView`에 추가한다.
  - 공통 컴포넌트: `AdaptiveStack`, `SectionContainer`, `SpriteSheetView`, `WordAccuracyCard`에 추가한다.
