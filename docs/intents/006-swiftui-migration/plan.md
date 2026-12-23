# Plan: UIKit 코드를 SwiftUI로 옮기기 (from intent.md 2026-12-14)
Source: ./spec.md
Status: approved

## 바뀌는 파일 (Files that change)

경로는 저장소 루트 기준이다. 화면별 세부 파일은 "작업 순서"의 각 단계에 적는다.

### 새로 만드는 파일

- `Danogotchi/App/Root/DanogotchiApp.swift`, `AppFeature.swift`, `AppView.swift` (new)
- `Danogotchi/App/DI/AppDependencies+LiveClients.swift` (new): live 클라이언트를 `DependencyValues`에 넣는 함수 하나
- `Danogotchi/Feature/<화면>/Reducer/<화면>Feature.swift`, `<화면>Client.swift`, `View/<화면>View.swift` (new): 화면 12개
- `*FlowFeature.swift`와 `*FlowView.swift` (new): 6개
  - `Feature/Onboarding/`, `Feature/Library/`, `Feature/Quiz/`, `Feature/Setting/`에 하나씩
  - `Feature/StudyStats/`의 `StudyStatsFlowFeature`
  - `Feature/Main/`의 `MainFeature`·`MainView`
- `Danogotchi/Feature/Setting/View/MailComposeView.swift`, `SafariView.swift` (new): `UIViewControllerRepresentable`
- `Danogotchi/Feature/SearchTheme/Components/WaterfallColumns.swift` (new): 짧은 열 배치 순수 함수와 2열 View
- `Danogotchi/DesignSystem/Components/` SwiftUI 컴포넌트 (new)
  - UIKit 컴포넌트와 같은 이름 6개: `PrimaryFillButton`, `RoundedTextField`, `CircularIconButton`, `CustomProgressView`, `PetSpriteView`, `WeatherSpriteView`
  - 그 밖에 `FlowLayout`, `ToastModifier`, `SpriteAnimation`(프레임 선택 순수 함수)
- `Danogotchi/App/Assets.xcassets/Colors/*.colorset` 11개 (new)
  - 의미 색 7개: `textSecondary`, `card`, `surface`, `groupedBackground`, `outline`, `inverse`, `onInverse`
  - 코드에 적힌 색 4개: `appWhite`, `appGreen`, `appRed`, `surfaceDark`
- `DanogotchiTests/<화면>FeatureTests.swift` 12개 (new). 이름은 "테스트 대응표"를 따른다.
- `DanogotchiTests/*FlowFeatureTests.swift` 6개, `AppFeatureTests.swift`, `WaterfallColumnsTests.swift`, `SpriteAnimationTests.swift`, `LiveClientsTests.swift` (new)
- `DanogotchiUITests/Screens/<화면>Screen.swift` (new): 화면 객체 약 15개
- `docs/records/swiftui-migration.md` (new)

### 고치는 파일

- `Danogotchi/App/AppDelegate.swift` (modified): `@main`과 IQKeyboardManager를 지운다.
- `Danogotchi/App/DI/*.swift` (modified)
  - 각 `*DIContainer`의 `make<화면>ViewModel`을 `make<화면>Client`로 바꾼다.
  - 각 컨테이너에 `installLiveClients(into:)`를 둔다.
- `Danogotchi/App/UITesting/*.swift` (modified)
  - 시드 시점을 옮긴다.
  - 기능 대체 구현을 클라이언트 대체 값으로 바꾼다.
  - 학습 통계 바로 시작을 루트 초기 상태로 바꾼다.
- `Danogotchi/Util/CrashReporter.swift` (modified): `screenDidAppear`에 DEBUG 전용 `AppLogger.ui` 로그를 더한다.
- `Danogotchi/Feature/Calendar/`, `Feature/StudyStats/`, `Feature/PhotoTheme/`의 Reducer·View (modified): init 클로저를 클라이언트와 delegate 액션으로 바꾼다.
- `Danogotchi/Feature/SearchTheme/Model/ThemeImageViewData.swift` (modified): id만 비교하는 `==`·`hash`를 지우고 합성 `Equatable`로 바꾼다. `TestStore` 상태 비교에 필요하다.
- `Danogotchi/DesignSystem/Tokens/*.swift` (modified)
  - `AppColor`·`AppFont`는 SwiftUI 타입을 돌려준다.
  - `BookTopic.color`·`PetCareStat.color`는 `Color`를 돌려준다.
  - `AppearanceMode.icon`은 SF Symbol 이름을 돌려준다.
- `Danogotchi/Info.plist`, `Danogotchi.xcodeproj/project.pbxproj`, `Danogotchi.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved` (modified)
- `.swiftlint.yml`, `docs/rules/test-types.md` (modified)
- `DanogotchiUITests/*UITests.swift` 11개, `UITestHelpers.swift` (modified)
- `DanogotchiTests/` 기존 테스트 (modified)
  - `AppDIContainerTests`, `CalendarFeatureTests`, `StudyStatsFeatureTests`, `PhotoThemeFeatureTests`
  - `PetSpriteTests`, `WeatherSpriteTests`

### 지우는 파일

- `Danogotchi/App/SceneDelegate.swift`, `Danogotchi/App/Coordinator/` 3개
- `Danogotchi/App/Base.lproj/LaunchScreen.storyboard`, `App/ko.lproj/LaunchScreen.strings`, `App/ja.lproj/LaunchScreen.strings`
- `Danogotchi/Feature/Common/` 9개
  - `BaseViewController`, `BaseViewModel`, `AlertPresenter`, `ToastPresentable`, `Coordinator`
  - `Observable+AsyncStream`, `UIConfigurationLayout`, `UICollectionView+Extension`, `UIView+Extension`
- 화면 12개의 `View/*ViewController.swift`, `ViewModel/*.swift`, UIKit 셀·컴포넌트
- `Feature/Library/Coordinator/`, `Feature/Quiz/Coordinator/`, `Feature/Setting/Coordinator/`
- `Feature/SearchTheme/Components/WaterFallLayout.swift`
- `Feature/ExploreVocab/Components/CardBlurView.swift`의 `TransparentBlurView`
- 이름을 `UIKit*`로 바꿔 두었던 UIKit 토큰·컴포넌트(1-2, 1-3 단계)
- `DanogotchiTests/`의 기존 테스트 18개 파일
  - RxSwift ViewModel 테스트 14개
  - `QuizCoordinatorTests`, `AppFlowCoordinatorTests`, `PhotoThemeCoordinatorTests`, `WaterfallLayoutTests`

## 작업 순서 (Order of work)

**모든 단계에 공통으로 적용하는 규칙:**

- **브랜치:** `develop/v2.6.0`에서 `refactor/swiftui-<slug>`로 만들고, PR은 `/request-review` 흐름으로 `develop/v2.6.0`에 보낸다.
  - 0단계와 1단계는 단계마다 브랜치 하나, PR 하나다. 하위 단계(0-1, 0-2, 1-1 ~ 1-5)는 커밋 단위다.
  - 0단계는 `refactor/swiftui-baseline`, 1단계는 `refactor/swiftui-foundation`이다.
  - 2단계와 3단계는 하위 단계마다 브랜치와 PR을 만든다.
- **확인 순서:**
  1. 영향받는 단위 테스트 suite를 실행한다.
  2. PR 전에 Unit·Integration 플랜을 실행한다.
  3. 그 단계가 고친 화면의 UI 테스트 파일을 `-retry-tests-on-failure -test-iterations 2`로 실행한다.
  4. MobileBuildMCP로 화면을 조작하고 스크린샷을 남긴다.
  5. 화면 진입 기록 순서를 0-1 기준과 비교한다.
- **UI 테스트:** UI 테스트는 같은 Mac에서 한 번에 하나만 돌린다. 병렬 워크트리라도 시뮬레이터를 함께 쓰지 않는다.

### 0. 준비

- [x] 0-1. 마이그레이션 전 기록
  - **로그 추가:** `CrashReporter.screenDidAppear`에 `#if DEBUG` `AppLogger.ui.debug("screen: \(name, privacy: .public)")`를 더한다.
  - **화면 진입 기록 기준:** spec A1~A19 조작을 MobileBuildMCP로 한 번씩 하고, `screen:` 로그 순서를 `docs/records/swiftui-migration.md`의 "화면 진입 기록 기준"에 흐름별로 적는다. 모달을 닫은 뒤 다시 기록되는 것도 포함한다.
  - **전후 비교 "전" 칸:** spec 설계 "비교 자료" 표의 항목을 잰다.
  - 확인: Unit 플랜 통과, 기록 문서 작성
- [x] 0-2. 시험
  - 시험 코드는 버리는 브랜치 `spike/swiftui-migration`에 두고 push하지 않는다. 결과만 `docs/records/swiftui-migration.md` "시험 결과"에 적어 0단계 브랜치에 커밋한다.
  - **시험 환경:**
    - 로컬 런타임 iOS 26.5, 27.2에서 시험한다.
    - iOS 17 런타임이 없으므로 설치할지 사용자에게 묻는다. 설치하지 않으면 iOS 17은 확인하지 못한 것으로 적는다.
  - **(a) 단어 카드 무한 페이징:**
    - 방법: 항목 3벌 `LazyVStack` + `scrollTargetBehavior(.paging)` + `scrollPosition(id:)`. 멈춘 뒤 가운데 벌로 애니메이션 없이 옮긴다.
    - 확인할 것: 빠르게 연속으로 넘길 때 튀지 않는지, 1개일 때 스크롤이 막히는지, VoiceOver로 넘길 수 있는지
    - **실패하면 여기서 멈추고 사용자에게 대안을 묻는다.**
  - **(b) XCUITest 요소 종류 표:**
    - 확인할 것: 아래 SwiftUI 요소가 XCUITest에서 무엇으로 보이는지
      - `List` 행, `LazyVStack` 안 `Button`, `Toggle`, 이미지 세그먼트 `Picker`
      - 빈 `TextField`의 `value`, `alert`, `confirmationDialog`, `NavigationStack` 뒤로 버튼
      - `if`로 뺀 버튼과 `.hidden()` 버튼의 `exists`·`isHittable`
      - 식별자만 있는 장식 View(`pet.weather.<type>`)
      - 컨테이너 식별자가 자식에게 퍼지는지(`.accessibilityElement(children: .contain)` 유무)
    - 결과로 화면 객체 작성 기준을 정한다.
    - 단언을 바꿔야 하는 경우가 나오면 사용자에게 묻는다.
  - **(c) 중첩 `fullScreenCover`:** 퀴즈 위 학습 완료를 한 번에 닫기, 루트를 애니메이션 없이 교체하기
  - **(d) 사진 선택기 자동 열기:** `fullScreenCover`와 push 직후 첫 등장 액션으로 `photosPicker`를 열 때 무시되지 않는지
  - **(e) `onAppear` 시점:** pop으로 돌아올 때, `fullScreenCover`를 닫을 때, `sheet`를 닫을 때 각각 불리는지
  - **(f) 화면 모드 첫 프레임:**
    - SwiftUI `App`에서 저장된 다크 모드가 첫 프레임부터 적용되는지 본다.
    - `AppDIContainer`가 화면 픽셀 크기와 창을 얻는 방법을 정한다. 연결된 `UIWindowScene`에서 늦게 읽는 방법 등이다.
    - 허용 목록 밖 `import UIKit`이 필요해지면 사용자에게 묻는다.
  - **(g) IQKeyboardManager와 SwiftUI 키보드 회피:**
    - IQKeyboardManager가 켜진 상태에서 `UIHostingController` 안 SwiftUI `TextField`를 띄워 키보드 회피가 두 번 일어나는지 본다.
    - IQKeyboardManager를 꺼도 UIKit 입력 화면 3개(단어 추가, 펫 이름, 배경 테마 검색)의 입력칸이 가려지지 않는지 본다.
    - 문제가 없으면 IQKeyboardManager 제거를 1-5 단계로 당긴다(계획 변경 기록에 남김).
  - **(h) live 클라이언트를 앱 시작에서 한 번에 넣기:**
    - 앱 시작에서 `prepareDependencies`를 한 번 불러 live 클라이언트를 넣고, Store마다 쓰는 `withDependencies`를 없앨 수 있는지 본다.
    - 확인할 것:
      - 단위 테스트는 앱을 호스트로 실행된다(`TEST_HOST`). 앱 시작에서 준비한 live 값이 테스트로 새지 않고, 값을 넣지 않은 클라이언트가 지금처럼 unimplemented로 실패하는지
      - 클라이언트에 처음 접근하기 전에 `AppDIContainer`를 만들 수 있는지((f)와 함께 봄). 같은 키는 한 번만 준비할 수 있다.
      - UI 테스트 대체 값을 같은 준비 안에서 넣을 수 있는지
    - 되면 1-4의 Store별 `withDependencies`를 이 방식으로 바꾼다(계획 변경 기록에 남김). 안 되면 아래 계획대로 한다.
  - 확인: 시험 결과 문서 작성. (a)·(b)·(f)·(h) 결과에 따라 아래 단계를 고쳐야 하면 계획 변경 기록에 남긴다.

### 1. 공용 준비

1-1 ~ 1-5는 한 브랜치에서 차례로 커밋한다.

- [x] 1-1. UI 테스트 화면 객체 (UIKit 그대로인 상태에서)
  - **화면 객체 작성:** `DanogotchiUITests/Screens/<화면>Screen.swift`를 만든다. 테스트 본문의 `app.` 쿼리를 모두 화면 객체 프로퍼티·메서드로 옮긴다.
    - 대상: 온보딩 4개, 내 사진 테마, 단어 둘러보기, 펫, 단어장 목록·상세, 단어 추가, 퀴즈, 학습 완료, 설정, 캘린더, 학습 통계
    - 공용 실행 도우미와 `element(_:)`는 `UITestHelpers.swift`에 둔다.
    - SwiftUI로 옮긴 뒤 달라지는 요소 종류는 `docs/records/swiftui-migration.md` "시험 결과 (b)"의 표와 "화면 객체를 쓸 때 지킬 것"을 따른다.
  - **변경 범위:** 테스트 이름, 시나리오, 단언은 바꾸지 않는다. 쿼리 문자열도 이 단계에서는 바꾸지 않는다(옮기기만).
  - 확인: UI 테스트 전체 43개 통과. 테스트 본문에 `app.` 쿼리가 없는지 `grep`으로 확인.
- [x] 1-2. 디자인 토큰
  - **기존 UIKit 토큰 이름 바꾸기:** 기존 UIKit 토큰을 `UIKitAppColor`·`UIKitAppFont`로 바꾼다. 아직 UIKit인 화면이 이 이름을 쓰고, 3-4에서 지운다.
    - `BookTopic.color`·`PetCareStat.color`는 `uiColor`로 바꾼다.
  - **컬러셋:** 컬러셋 11개를 만든다. 값은 지금 `AppColor.swift`의 `dynamic(light:dark:)`와 직접 적은 RGB 그대로다.
  - **SwiftUI 토큰:**
    - `AppColor`는 컬러셋을 읽는 `Color`를 돌려준다. `pastel(for:)`는 지금 계산식 그대로 `Color(hue:saturation:brightness:)`를 쓴다.
    - `AppFont`는 같은 이름의 `Font`를 고정 크기(`fixedSize`)로 돌려준다.
    - Dynamic Type을 따르는 `AppFont.scaled(_:relativeTo:)`를 둔다.
    - v2.6.0 후속 변경(#76): 고정 크기를 지웠다. 같은 이름의 `Font`도 `scaled`로 만들어 글자 크기 설정을 따른다.
  - **이미 SwiftUI인 화면:** 캘린더·학습 통계·내 사진 테마·단어 카드의 `Color(AppColor.x)`, `Font(AppFont.x)`, `CalendarStyle.font`, `StudyStatsStyle.font`를 새 토큰으로 바꾼다.
    - 캘린더·학습 통계는 `scaled`를, 나머지는 고정 크기를 쓴다.
      - v2.6.0 후속 변경(#76): 모든 화면이 글자 크기 설정을 따른다.
  - 확인: 바꾼 SwiftUI 화면을 라이트·다크로 스크린샷 비교. `ExploreNavigationUITests`, `CalendarUITests`, `StudyStatsUITests` 통과.
- [x] 1-3. SwiftUI 공용 컴포넌트
  - **UIKit 컴포넌트 이름 바꾸기:** UIKit 컴포넌트 6개를 `UIKit<이름>`으로 바꾼다. 예: `UIKitPrimaryFillButton`. 쓰는 곳도 함께 바꾼다.
  - **같은 이름의 SwiftUI 컴포넌트를 만든다:**
    - `PrimaryFillButton`: 비활성 색은 지금 `configurationUpdateHandler` 값을 따른다.
    - `RoundedTextField`: 자동 대문자·자동 수정을 끈다.
    - `CircularIconButton`: 블러 배경
    - `CustomProgressView`: 0.25초 애니메이션
    - `PetSpriteView`·`WeatherSpriteView`: `TimelineView`에 `SpriteAnimation`으로 프레임을 고르고 `Image(decorative:scale:)`에 `interpolation(.none)`을 쓴다. 정지 프레임도 지원한다.
  - **새 공용 도우미:**
    - `FlowLayout`: `Layout`으로 줄바꿈 배치
    - `ToastModifier`: `.toast(message:onDismiss:)`. 가운데에 0.8초 보인 뒤 `onDismiss`를 부른다.
    - 테두리 모디파이어: `UIView+Extension.applyBorder` 대응
  - 각 파일에 `#Preview`를 둔다.
  - **테스트:** `SpriteAnimationTests`를 쓴다. 기존 `CALayer` 테스트 7개의 규칙을 순수 함수로 확인한다("테스트 대응표"). 기존 `PetSpriteTests`·`WeatherSpriteTests`는 `UIKit*` 이름으로 고쳐 3-4까지 둔다.
  - 확인: 단위 테스트, `#Preview` 스크린샷
- [x] 1-4. 의존성 클라이언트 틀과 기존 SwiftUI 기능 전환
  - **live 클라이언트 설치 함수:**
    - `AppDependencies+LiveClients.swift`에 `func installLiveClients(into values: inout DependencyValues)`를 둔다.
    - 각 `*DIContainer`의 `installLiveClients(into:)`를 차례로 부른다. 처음에는 빈 함수다.
    - 흐름 단계는 자기 컨테이너 파일만 고친다(병렬 충돌 방지).
  - **기존 기능을 클라이언트로 바꾸기:**
    - 대상: `CalendarFeature`, `StudyStatsFeature`, `PhotoThemeFeature`
    - init의 `fetch`·`savePhotoThemeUseCase`·`reportError`·`previewPixelSize`는 `@DependencyClient`(`CalendarClient`, `StudyStatsClient`, `PhotoThemeClient`)로 옮긴다.
    - `onClose`·`onNavigate`·`onThemeSaved`는 `Action.delegate`로 바꾼다.
  - **전달용 Reducer:**
    - `SceneDelegate`가 `AppDIContainer`를 만든 직후 `prepareDependencies { container.installLiveClients(into: &$0) }`를 한 번 부른다(0-2 (h)). Coordinator는 Store를 만들 때 `withDependencies`를 쓰지 않는다.
    - `MainCoordinator`, `OnboardingCoordinator`, `SettingCoordinator`는 delegate 액션을 Coordinator 클로저로 넘기는 `Reduce`를 덧붙인다. 덧붙이는 코드는 `Reducer+Forwarding.swift`의 `forwarding(_:to:)` 하나에 둔다. 예:

    ```swift
    let store = Store(initialState: CalendarFeature.State()) {
        CalendarFeature().forwarding(\.delegate, to: onDelegate)
    }
    ```

    - `forwarding`은 Coordinator를 `Reduce` 안에서 직접 부르지 않고 `.run` effect에서 부른다. 액션을 처리하는 중에 같은 Store로 액션을 다시 보내면 런타임 경고가 난다(TCA `Core.swift:85`, 1.25 마이그레이션 가이드).
  - **live 클로저의 실행 스레드:**
    - `.run` effect는 메인 스레드 밖에서 클라이언트를 부를 수 있다.
    - `viewContext`로 만든 Repository(단어장, 펫)를 쓰는 live 클로저가 메인 스레드에서 부르는지 확인한다. 아니면 클로저를 `@MainActor`로 만든다. 흐름 단계도 클라이언트를 더할 때 같은 기준을 따른다.
  - **사진 선택기 자동 열기:** Coordinator가 `store.isPickerPresented = true`를 쓰던 것을 `PhotoThemeFeature`의 첫 등장 액션으로 옮긴다(0-2 (d) 결과를 따름).
  - **UI 테스트 대체 구현:** `UITestingSupport`의 `make*FeatureIfRequested`는 클라이언트 대체 값을 넣는 함수로 바꾼다. 같은 `prepareDependencies` 안에서 live 값을 넣은 뒤에 부른다.
  - **테스트:**
    - `CalendarFeatureTests`·`StudyStatsFeatureTests`·`PhotoThemeFeatureTests`를 `withDependencies`와 delegate 액션 확인으로 고친다.
    - `LiveClientsTests`를 쓴다. 테스트 컨테이너(인메모리 Core Data, 가짜 네트워크)로 `withDependencies { container.installLiveClients(into: &$0) }`를 부른 뒤, 클라이언트마다 읽기 엔드포인트 하나를 호출한다. 빠진 클라이언트는 unimplemented 이슈로 실패한다.
  - **Preview:** 세 기능의 `#Preview`는 Store에 `withDependencies`로 보여 줄 값을 넣는다(spec 설계 "의존성"의 Preview).
  - 확인: `CalendarUITests`, `StudyStatsUITests`, `PhotoThemeOnboardingUITests`, `SettingUITests` 통과
- [x] 1-5. LaunchScreen
  - **지우기:**
    - `LaunchScreen.storyboard`와 `ko.lproj`·`ja.lproj`의 `LaunchScreen.strings`를 지운다.
    - `project.pbxproj`의 `INFOPLIST_KEY_UILaunchStoryboardName` 두 줄을 지운다.
  - **더하기:** `Info.plist`에 `UILaunchScreen` → `UIColorName` = `backgroundColor`를 넣는다.
  - **IQKeyboardManager 제거 (0-2 (g)로 당김):**
    - `AppDelegate`의 `import IQKeyboardManagerSwift`와 `IQKeyboardManager.shared.isEnabled = true`를 지운다.
    - `project.pbxproj`에서 IQKeyboardManager의 `XCRemoteSwiftPackageReference`·제품 의존을 지우고 `Package.resolved`를 다시 만든다.
    - 확인: 펫 이름, 배경 테마 검색, 단어 추가 화면에서 키보드를 띄운 스크린샷. `OnboardingFlowUITests`, `VocabBookEditUITests` 통과.
  - 확인:
    - 시뮬레이터에서 앱을 지웠다 다시 설치하고 라이트·다크 런치 화면을 스크린샷으로 남긴다.
    - `.app` 안에 `LaunchScreen.storyboardc`가 없는지 확인한다.

### 2. 흐름별

- **순서:** 2-1을 먼저 합쳐 방식을 굳힌다. 그 뒤 2-2, 2-3, 2-6과 3-1은 병렬 워크트리(`Danogotchi-iOS-<slug>`)로 해도 된다. 2-4와 2-5는 2-3 뒤에 한다.
- **화면마다 지킬 것:**
  - **식별자:** 기존 ViewController·셀의 `accessibilityIdentifier`·`accessibilityLabel`·`accessibilityValue`·특성을 `grep`으로 모아 새 View에 같은 문자열로 붙인다.
  - **화면 진입 기록:** View `onAppear`에서 `CrashReporter.screenDidAppear("<지금 ViewController 이름>")`을 부른다.
  - **알림:** `@Presents var alert: AlertState<Action.Alert>?`로 띄운다. 액션 시트는 `ConfirmationDialogState`로 띄운다.
  - **번역하지 않는 영어:** 지금 번역하지 않는 영어 문구(`Add a word`, `Edit a word`, `Vocabulary`, 품사 이름 등)는 `Text(verbatim:)`으로 쓴다.
  - **숨김:** 지금 숨기던 요소는 `if`로 그리지 않는다.
  - **Preview:** `#Preview`의 Store에는 `withDependencies`로 보여 줄 클라이언트 값을 넣는다. `.dependencies` preview trait은 쓰지 않는다(iOS 18 이상).
  - **Store 만드는 곳:** live 값은 앱 시작에서 한 번 넣었으므로 Store에는 `withDependencies`를 쓰지 않는다(0-2 (h)). 새 클라이언트는 자기 컨테이너의 `installLiveClients`와 `LiveClientsTests`에 더한다.
  - **UI 테스트 요소:** `Toggle`은 안쪽 스위치를 탭하고, 컨테이너 식별자에는 `.accessibilityElement(children: .contain)`을 함께 쓴다(`docs/records/swiftui-migration.md` "시험 결과 (b)").
  - **테스트의 기본 dependency:** `uuid`·`date`·`continuousClock`을 쓰는 Reducer의 테스트는 값을 넣는다. 예: `.incrementing`, `.constant(...)`, `TestClock()`
  - **지우기:** 지운 ViewModel·ViewController를 쓰던 `*DIContainer` 함수도 지운다.

- [x] 2-1. 학습 흐름 (첫 흐름)
  - 브랜치 `refactor/swiftui-flows` (2단계 전체가 이 브랜치의 PR 하나)
  - **새로 만들기:** `QuizFeature`, `CompleteQuizFeature`, `QuizFlowFeature`(퀴즈와 학습 완료 `fullScreenCover`)와 `QuizClient`, `QuizFlowView`
  - **퀴즈 동작:**
    - 1초 자동 넘김은 `continuousClock`으로 Reducer에 둔다.
    - 세션 ID와 시작 시각은 `uuid`·`date`로 받는다.
    - 보기 섞기는 `withRandomNumberGenerator`로 한다.
    - 단계(`acceptingAnswer`, `unsavedAnswer`, `answered`, `unsavedResult`, `completed`, `ended`)는 State의 enum으로 옮긴다.
      - v2.6.0 후속 변경(#66): 저장 중과 저장 실패를 함께 나타내므로 `answerFailed`·`commitFailed`에서 이름을 바꿨다.
  - **흐름 동작:**
    - "학습 중단" 확인 알림은 `QuizFlowFeature`가 띄운다.
    - "계속 학습하기"는 퀴즈 State를 새로 만들어 바꾸고 학습 완료를 닫는다. 단어가 없거나 4개 미만이면 흐름을 닫고, 오류면 알림을 띄운다.
    - "틀린 문제 다시 풀기"는 틀린 단어로 퀴즈 State를 바꾼다.
  - **띄우는 곳:** `MainCoordinator.exploreVocabDidTapStartQuiz`가 `QuizFlowView`를 `UIHostingController`로 전체 화면에 띄운다. 전달용 `Reduce`로 `.delegate(.finished)`를 받아 닫는다.
  - **지우기:** `QuizCoordinator`, `QuizViewController`, `QuizViewModel`, `QuisQuestionCard`, `ChoiceButton`(SwiftUI로 다시 만듦), CompleteQuiz의 ViewController·ViewModel·UIKit 컴포넌트
  - **테스트:** `QuizViewModelTests` 7 → `QuizFeatureTests`, `CompleteQuizViewModelTests` 3 → `CompleteQuizFeatureTests`, `QuizCoordinatorTests` 5 → `QuizFlowFeatureTests`
  - 확인: `QuizFlowUITests` 통과. 화면 진입 기록 `QuizViewController`, `CompleteQuizViewController`
- [x] 2-2. 단어장 흐름
  - 브랜치 `refactor/swiftui-library`
  - **새로 만들기:** `LibraryFeature`, `VocabBookDetailFeature`, `AddVocabFeature`, `LibraryFlowFeature`(`StackState`: bookDetail, addVocab)와 각 Client
  - **단어장 목록:**
    - `navigationTitle(Text(verbatim: "Vocabulary"))`과 큰 제목을 쓴다.
    - 카드는 화살표 버튼만 누를 수 있다. `library.book.<id>`에 라벨·값을 함께 붙인다.
  - **단어장 상세:**
    - 셀 식별자는 컨테이너에 붙이고 안쪽 텍스트는 따로 보이게 한다(0-2 (b) 결과).
    - 수정·삭제는 `ConfirmationDialogState`로 한다.
    - 빈 상태 문구와 + 버튼은 내 단어장에서만 보인다.
  - **흐름 동작:**
    - 단어 수정 완료 → pop → 상세에 토스트 "단어가 수정 되었습니다." → 목록 다시 읽기
    - 단어 추가는 화면에 남아 입력을 비우고 토스트 "단어가 추가 되었습니다."를 띄운다.
  - **띄우는 곳:** `MainCoordinator.exploreVocabDidTapLibrary`가 띄운다. 닫힐 때 UIKit 단어 둘러보기의 `viewWillAppear`가 지금처럼 새로고침한다.
  - **지우기:** `LibraryCoordinator`, 화면 3개의 ViewController·ViewModel·셀, `PaddingLabel`
  - **테스트:** `LibraryViewModelTests` 2, `VocabBookDetailViewModelTests` 9, `AddVocabViewModelTests` 5, `PersistenceViewModelTests` 중 5개 → 각 `FeatureTests`. 흐름 이동은 `LibraryFlowFeatureTests`로 확인한다.
  - 확인: `VocabBookFlowUITests`, `VocabBookEditUITests` 통과
- [x] 2-3. 배경 테마 검색 (두 Coordinator에서 띄움)
  - 브랜치 `refactor/swiftui-search-theme`
  - **새로 만들기:** `SearchThemeFeature`(`mode: .onboarding/.settings`)와 `SearchThemeClient`, `SearchThemeView`
  - **목록과 검색:**
    - 2열은 `WaterfallColumns`로 그린다. 짧은 열 배치는 순수 함수다.
    - 끝 근처 항목의 `onAppear`에서 다음 쪽을 읽는다.
    - 쪽을 이어 붙일 때 같은 id는 처음 것만 남긴다.
    - 검색은 `onSubmit`에서만, 같은 검색어는 첫 쪽이 실패했을 때만 다시 실행한다. 첫 검색어는 `library`다.
      - v2.6.0 후속 변경(#67): 처음에는 같은 검색어를 다시 실행하지 않아, 첫 쪽이 실패하면 같은 검색어로 재시도할 수 없었다. 처음 자동 검색(`library`)이 실패하면 화면이 다시 나타날 때 다시 찾는다.
  - **고르기와 저장:**
    - 선택은 Reducer State에 둔다. 같은 사진을 다시 누르면 선택이 풀린다.
    - 선택이 없으면 제출 버튼을 그리지 않는다.
    - 저장 중에는 입력, 내 사진 버튼, 목록을 막는다.
  - **띄우는 곳:**
    - `OnboardingCoordinator.showSearchTheme`와 `SettingCoordinator.didTapSearchTheme`가 `UIHostingController`로 push하고, 전달용 `Reduce`로 `themeSaved`·`myPhotoTapped`를 받는다.
    - 온보딩은 내비게이션 바를 숨기고 화면 안 버튼을 쓴다. 설정은 툴바 버튼을 쓴다.
  - **그대로 쓰기:** `RemoteImageLoader`(허용 목록)
    - v2.6.0 후속 변경(#63): UIKit 없이 바꿔 허용 목록에서 빠졌다.
  - **지우기:** `SearchThemeViewController`, `SearchThemeViewModel`, `ThemeImageCollectionViewCell`, `WaterFallLayout.swift`
  - **테스트:** `SearchThemeViewModelTests` 6, `SearchThemeSavingTests` 4 → `SearchThemeFeatureTests`. `WaterfallLayoutTests` 5 → `WaterfallColumnsTests` 2(3개는 대응표의 이유로 지움).
  - 확인: `OnboardingFlowUITests`(테마 부분), `SettingUITests`(테마 부분), `PhotoThemeOnboardingUITests` 통과
- [x] 2-4. 온보딩 흐름 (2-3 뒤)
  - 브랜치 `refactor/swiftui-onboarding`
  - **새로 만들기:** `OnboardingInterestFeature`, `EggSelectionFeature`, `OnboardingPetNameFeature`, `OnboardingFlowFeature`와 각 Client
    - `OnboardingFlowFeature`의 구성: 루트 interest 또는 eggSelection, `StackState`(searchTheme, eggSelection, petName), `@Presents` photoTheme
  - **화면 동작:**
    - 관심 주제는 `FlowLayout` 칩으로 그린다. 하나만 고를 수 있고, 다운로드 중에는 고를 수 없다.
    - 알 선택은 3열 9칸이다. 준비 중인 칸도 누를 수는 있지만 무시한다. `PetSpriteView` 정지 프레임을 쓴다.
    - 펫 이름은 공백을 빼고 10자까지 받는다. 완료 버튼은 키보드 위에 있다.
  - **흐름 동작:**
    - 테마를 저장한 뒤 온보딩 완료 여부를 확인한다. 확인에 실패하면 "데이터 조회 실패" 재시도 알림을 띄운다.
    - 내 사진 테마는 `fullScreenCover`로 띄운다(제목 "내 사진으로 지정", 닫기 버튼). 저장하면 닫은 뒤 테마 저장과 같은 갈래로 간다.
  - **띄우는 곳:** `AppFlowCoordinator.startOnBoardingFlow`가 `OnboardingFlowView`를 창 루트로 둔다. 전달용 `Reduce`로 `.delegate(.completed)`를 받아 `switchToMainScene`을 부른다.
  - **지우기:** `OnboardingCoordinator`, 화면 3개의 ViewController·ViewModel·셀
  - **테스트:** `OnboardingInterestViewModelTests` 7, `EggSelectionViewModelTests` 4, `OnboardingPetNameViewModelTests` 10, `PersistenceViewModelTests` 중 1개 → 각 `FeatureTests`. 흐름 이동은 `OnboardingFlowFeatureTests`로 확인한다.
  - 확인: `OnboardingFlowUITests`, `PhotoThemeOnboardingUITests` 통과
- [x] 2-5. 설정 흐름 (2-3 뒤)
  - 브랜치 `refactor/swiftui-setting`
  - **새로 만들기:** `SettingFeature`, `SettingFlowFeature`와 `SettingClient`, `MailComposeView`, `SafariView`
    - `SettingFlowFeature`의 구성: `StackState`(searchTheme, photoTheme), `@Presents`(mail, safari, alert)
  - **화면 구성:**
    - 화면은 `List`의 `insetGrouped`이고, 머리글은 일반 / 지원 및 피드백 / 앱 정보다.
    - 알림은 `Toggle`로 한다. 실패하면 알림을 띄우고 원래 값으로 되돌린다.
    - 화면 모드는 이미지 세그먼트 `Picker`로 한다. 라벨은 지금 `accessibilityLabel` 문자열이다.
  - **메뉴 동작:**
    - 문의하기: 메일을 보낼 수 없으면 "메일 전송 실패", 보내면 "메일 전송 성공" 알림을 띄운다. 실패 결과는 `reportError`로 남긴다.
    - App Store: `openURL`로 연다.
    - 개인정보처리방침: `SafariView`를 띄운다(0-2 (b)·(e) 결과로 `sheet` 또는 `fullScreenCover`).
  - **흐름 동작:** 내 사진 테마를 저장하면 루트로 pop한다.
  - **띄우는 곳:** `MainCoordinator.exploreVocabDidTapSetting`
  - **지우기:** `SettingCoordinator`, `SettingTabViewController`, `SettingTabViewModel`, `CustomHeaderView`
  - **테스트:** `SettingTabViewModelTests` 5 → `SettingFeatureTests`, `PhotoThemeCoordinatorTests` 1 → `SettingFlowFeatureTests`
  - 확인: `SettingUITests`, `ExploreNavigationUITests`(화면 모드) 통과
- [x] 2-6. 캘린더·학습 통계 흐름
  - 브랜치 `refactor/swiftui-study-stats-flow`
  - **새로 만들기:** `StudyStatsFlowFeature`
    - 구성: 루트 Calendar, `StackState`(stats, words), `@Presents` wordDetail
    - wordDetail은 `presentationDetents([.medium, .large])`와 `presentationDragIndicator(.visible)`를 쓴다.
    - 지금 `showStudyStats`의 "전환 중이거나 이미 띄운 것이 있으면 무시" 조건도 옮긴다.
  - **띄우는 곳:**
    - `MainCoordinator.didTapCalendarButton`이 띄운다.
    - `StudyStatsUITestingSupport.startStudyStatsIfRequested`는 `MainCoordinator` 대신 흐름 Store를 창 루트에 둔다.
  - **지우기:** `MainCoordinator.showStudyStats`
  - **테스트:** 이동 규칙을 `StudyStatsFlowFeatureTests`로 확인한다.
  - 확인: `CalendarUITests`, `StudyStatsUITests`, `ExploreNavigationUITests` 통과

### 3. 메인·루트·정리

3-1은 2-1 뒤 언제든, 3-2부터는 차례로 한다.

- [x] 3-1. 펫
  - 브랜치 `refactor/swiftui-app` (3단계 전체가 이 브랜치의 PR 하나)
  - **새로 만들기:** `PetFeature`와 `PetClient`, `PetView`(제목 바와 닫기 버튼을 위한 `NavigationStack`)
  - **화면 동작:**
    - 날씨 배경과 펫은 `WeatherSpriteView`·`PetSpriteView`로 그린다.
    - 하트 바, 돌보기 2열 버튼, 레벨업(최대 레벨이면 숨김), 부활(죽었을 때만, 확인 알림), DEBUG 레벨 ± 버튼을 둔다.
    - 오류·거절은 토스트로 보인다.
  - **새로고침:** 처음 나타날 때와 `scenePhase`가 `.active`가 될 때 새로고침한다. 날씨는 읽는 중에 다시 부르지 않는다.
  - **띄우는 곳:** `MainCoordinator.didTapPet`
  - **지우기:** `PetViewController`, `PetViewModel`, `CareStatRowView`, `HeartBarView`(SwiftUI로 다시 만듦)
  - **테스트:** `PetViewModelTests` 14 → `PetFeatureTests`
  - 확인: `PetUITests` 통과, 펫 화면 CPU 사용량을 Instruments 또는 Xcode 게이지로 전후 비교
- [x] 3-2. 단어 둘러보기와 메인
  - 브랜치 `refactor/swiftui-app`
  - **새로 만들기:** `ExploreVocabFeature`와 `ExploreVocabClient`, `MainFeature`(`@Presents` destination: library, setting, calendar, quiz, pet), `MainView`
  - **단어 카드:**
    - 0-2 (a) 방식으로 무한 페이징한다: 3벌 `LazyVStack` + `scrollTargetBehavior(.paging)` + `scrollPosition(id:)`.
    - 가운데 벌로 옮기는 때는 iOS 18 이상에서 `onScrollPhaseChange`의 `.idle`, iOS 17에서 마지막 위치 변경 뒤 0.35초다. iOS 17 경로는 0-2에서 확인하지 못했으므로 이 단계에서 iOS 17 기기나 런타임으로 확인한다. 구하지 못하면 사용자에게 알린다.
    - 이웃 카드의 버튼도 접근성 트리에 올라온다. 화면 객체는 탭할 수 있는 요소를 고른다.
    - `CardBlurView`는 `Material` 위에 `environment(\.colorScheme, .light)`를 둔다. `TransparentBlurView`는 지운다.
    - 배경 테마 이미지는 지금처럼 메인 스레드 밖에서 디코드하고 0.3초 교차 전환으로 바꾼다.
  - **갱신:**
    - destination이 닫히면 `ExploreVocabFeature`에 새로고침을 보낸다.
    - `fullScreenCover(onDismiss:)`에서 `CrashReporter.screenDidAppear("ExploreVocabViewController")`를 부른다.
  - **띄우는 곳:** `AppFlowCoordinator.startMainFlow`가 `MainView`를 창 루트로 둔다.
  - **지우기:** `MainCoordinator`, `ExploreVocabViewController`, `ExploreVocabViewModel`, `MainWordCardCollectionViewCell`
  - **테스트:** `ExploreVocabViewModelTests` 10 → `ExploreVocabFeatureTests`. destination 열기·닫기·닫은 뒤 새로고침을 `MainFeatureTests`로 확인한다.
  - 확인: UI 테스트 전체 통과(메인이 모든 흐름의 입구다)
- [x] 3-3. 루트와 앱 진입점
  - 브랜치 `refactor/swiftui-app`
  - **루트 기능:**
    - `AppFeature.State.phase`: `.preparing`, `.failed`, `.onboarding(OnboardingFlowFeature.State)`, `.main(MainFeature.State)`
    - 데이터 준비, 학습 알림 재예약, 온보딩 완료 확인, 실패 재시도 알림은 지금 `AppFlowCoordinator.start()` 순서 그대로 effect로 옮긴다.
    - 온보딩 → 메인 전환에 0.3초 교차 전환을 둔다.
    - 나중에 스플래시 단계를 더할 자리는 `phase` enum이다(코드 주석 한 줄).
  - **앱 진입점:**
    - `DanogotchiApp`: `@UIApplicationDelegateAdaptor(AppDelegate.self)`, `WindowGroup { AppView(store:) }`
    - `AppDelegate`에서 `@main`과 scene 설정 메서드를 지운다.
    - `Info.plist`의 `UISceneConfigurations`를 지운다.
  - **창·화면 크기 (0-2 (f)):**
    - `AppDIContainer`는 `AppDelegate.didFinishLaunching`에서 `UIScreen.main.nativeBounds.size`로 만들고, 같은 곳에서 `prepareDependencies`를 부른다. `init`의 `window` 인자는 지운다.
      - v2.6.0 후속 변경(#71): `UIScreen.main`은 iOS 26에서 지원이 중단돼 쓰지 않는다. 컨테이너는 크기 없이 만들고, `ScreenSizeReader`가 루트 화면 크기 × `displayScale`을 `ScreenSize`에 기록한다. 크기가 정해지기 전에는 `AppView`를 만들지 않는다.
    - `WindowAppearanceApplier`는 연결된 scene의 창에 적용하고, `UIWindow.didBecomeVisibleNotification`을 받아 새로 보이는 창에도 적용한다.
    - `Info.plist`의 `UISceneDelegateClassName`이 남으면 `SceneDelegate`가 계속 불린다. `UISceneConfigurations`를 지운 뒤 창이 하나인지 확인한다.
  - **UI 테스트 지원:**
    - `UITestingSupport`의 초기화·시드는 `DanogotchiApp.init`에서 Store를 만들기 전에 부른다.
    - 학습 통계 바로 시작은 `AppFeature` 초기 상태(main + calendar destination)로 바꾼다.
  - **지우기:** `SceneDelegate`, `AppFlowCoordinator`, `Feature/Common/Coordinator.swift`
  - **테스트:** `AppFlowCoordinatorTests` 2 → `AppFeatureTests`. `AppDIContainerTests`는 ViewModel 대신 클라이언트를 만든다.
  - 확인: UI 테스트 전체 통과. 다크 모드로 저장한 뒤 다시 실행해 첫 프레임 스크린샷(A15). 설치 직후 실행(A1).
- [x] 3-4. 정리
  - 브랜치 `refactor/swiftui-app`
  - **UIKit 잔여 코드:**
    - `UIKitAppColor`, `UIKitAppFont`, `UIKit*` 컴포넌트 6개, `Feature/Common/`의 UIKit 파일 8개를 지운다.
    - `CardDisplayable`은 쓰는 곳이 없으면 지운다.
    - `PetSpriteTests`·`WeatherSpriteTests`에서 `UIKit*` 뷰를 쓰는 테스트를 지운다(1-3에서 대응 테스트를 만들어 둠).
  - **패키지:**
    - `project.pbxproj`에서 SnapKit, RxSwift, Toast-Swift의 `XCRemoteSwiftPackageReference`·제품 의존을 지운다(IQKeyboardManager는 1-5에서 지움).
    - `Package.resolved`를 다시 만든다.
  - **린트:**
    - `.swiftlint.yml`에서 RxSwift 위치 custom rule, `UIHostingController` 서브클래스 금지 rule, `prohibited_interface_builder`·`private_outlet`·`private_action`을 지운다.
    - Feature·DesignSystem의 `^import\s+UIKit\b`를 막는 custom rule을 더하고, 허용 목록 파일은 그 rule의 `excluded`로 뺀다.
    - `closure_parameter_position` 비활성화 주석의 근거(DiffableDataSource)가 없어졌으므로 규칙을 켜고 린트가 통과하는지 본다. 통과하지 않으면 주석만 고친다.
  - **문서:** `docs/rules/test-types.md` 규칙에 "UI 테스트의 요소 찾기는 `DanogotchiUITests/Screens/` 화면 객체에 둔다"를 더한다.
  - 확인: spec 성공 기준의 `grep` 4개, SwiftLint, `swiftformat --lint`, Unit·Integration·UI 전체
- [x] 3-5. 비교 자료와 전체 확인
  - 브랜치 `refactor/swiftui-app`
  - **비교 자료:** `docs/records/swiftui-migration.md`의 "후" 칸을 0-1과 같은 조건으로 채운다. 테스트 대응표 요약과 0-2 요소 종류 표도 넣는다.
  - **전체 확인:**
    - `/verify pr`로 전체 흐름을 확인한다.
    - MobileBuildMCP로 A1~A19를 조작하고 `screen:` 로그 순서를 0-1 기준과 비교한다.
    - 다크 모드에서 메일·Safari·알림이 다크인지 본다(A15).
  - 확인: spec 성공 기준 전부

## 위험 (Risks)

- **가장 위험: 단어 카드 무한 페이징(0-2 (a), 3-2)**
  - iOS 17 SwiftUI에는 스크롤이 멈춘 순간을 알려 주는 API가 없다. 가운데로 옮기는 순간에 위치가 튈 수 있다.
  - 대응: 다른 작업보다 먼저 시험한다. 안 되면 멈추고 사용자에게 묻는다.
  - 로컬에 iOS 17 런타임이 없어 최소 지원 OS에서 확인하지 못할 수 있다. 설치 여부를 0-2에서 묻는다.
- **앱 진입점 교체(3-3)**
  - 실수하면 앱이 실행되지 않는다. 데이터 준비 실패 처리, 푸시 등록, Firebase 초기화 순서가 바뀔 수 있다.
  - 대응:
    - `AppDelegate.didFinishLaunching`의 본문은 그대로 둔다.
    - 3-3은 다른 화면 작업이 모두 합쳐진 뒤 단독으로 한다.
    - 설치 직후 실행, 온보딩 완료 뒤 실행, 데이터 준비 실패(DEBUG 시드)를 모두 직접 확인한다.
- **토큰·컴포넌트 이름 바꾸기(1-2, 1-3)**
  - UIKit 화면 거의 전부를 기계적으로 고친다. 놓치면 빌드가 깨지고, 색을 잘못 옮기면 모든 화면 색이 바뀐다.
  - 대응:
    - 이름 바꾸기는 Xcode 리팩터링이나 `sed`로 한 번에 한다.
    - 컬러셋 값은 지금 RGB를 그대로 옮긴다.
    - 라이트·다크 스크린샷을 화면마다 전후 비교한다.
- **live 클라이언트 빠뜨림**
  - Release 빌드는 live 값이 없어도 알리지 않고 unimplemented 값을 쓴다. 부르면 throws endpoint는 에러를 던지고, 나머지는 아무 일도 하지 않거나 `nil`·기본값을 돌려준다(spec 우려사항 5). 그래서 기능이 오류 화면을 보이거나 소리 없이 멈출 수 있다.
  - 빠뜨릴 수 있는 곳은 클라이언트를 `installLiveClients`에 더하지 않은 경우다. live 값은 앱 시작에서 `prepareDependencies`로 한 번 넣으므로(0-2 (h)), Store를 만드는 곳에서 빠뜨리는 경우는 없다.
  - 대응: `LiveClientsTests`(1-4)가 모든 클라이언트를 한 번씩 호출한다. 새 클라이언트를 더하는 단계는 이 테스트에도 한 줄을 더한다.
- **화면 진입 기록 시점**
  - `onAppear`와 `viewDidAppear`의 차이로 Amplitude `screen_viewed` 수가 바뀔 수 있다.
  - 대응: 0-1에서 남긴 로그 순서와 단계마다 비교한다. 0-2 (e) 결과로 `onDismiss` 보완이 필요한 곳을 정한다.
- **IQKeyboardManager와 SwiftUI 키보드 회피 중복**
  - 0-2 (g)에서 확인했다. IQKeyboardManager가 켜져 있으면 SwiftUI 입력 화면의 위쪽 내용이 35pt 더 올라간다.
  - 대응: IQKeyboardManager를 1-5에서 지운다. 끈 상태에서 UIKit 입력 화면 3개가 가려지지 않는 것은 iPhone 17(iOS 27.2)에서만 확인했다. 더 작은 화면은 보지 못했다.
- **병렬 워크트리 충돌**
  - 충돌 지점: `Localizable.xcstrings`, `MainCoordinator`(2-1, 2-2, 2-5, 2-6, 3-1이 서로 다른 함수를 고침), `UITestingSupport.swift`, `AppDependencies+LiveClients.swift`
  - 대응:
    - 1-4에서 컨테이너별 `installLiveClients`를 미리 만들어 흐름 단계는 자기 컨테이너 파일만 고친다.
    - 문구 키는 새로 만들지 않고 기존 키를 쓴다.
    - 합칠 때는 먼저 합쳐진 쪽을 기준으로 다시 맞춘다(rebase).
- **문자열 카탈로그 자동 추출**
  - SwiftUI `Text("...")` 문자열은 빌드할 때 `Localizable.xcstrings`에 새 키로 들어간다. 지금 번역하지 않는 영어 문구가 새 키가 되면, 일본어 번역 규칙과 충돌하거나 화면 문구가 바뀐다.
  - 대응: `Text(verbatim:)` 규칙을 지킨다. PR마다 `Localizable.xcstrings`의 변경을 확인한다.
- **SwiftUI 접근성 트리 차이로 UI 테스트 실패**
  - 대응:
    - 화면 객체(1-1)와 0-2 (b) 표를 기준으로 고친다.
    - 단언을 바꿔야 하면 사용자에게 묻는다.
    - 실패 원인은 `xcrun xcresulttool get test-results tests`로 읽는다.
- **스프라이트 성능**
  - `TimelineView`가 매 프레임 View를 다시 계산한다.
  - 대응: 3-1에서 CPU 사용량을 전후 비교한다. 많이 늘면 `TimelineView(.animation(minimumInterval:))`로 스프라이트 프레임 간격에 맞춘다.

## 선택하지 않은 방법 (Alternatives not chosen)

- **공용 컴포넌트를 흐름마다 필요할 때 만들기:** 병렬 흐름이 같은 컴포넌트(`PrimaryFillButton`, `PetSpriteView` 등)를 동시에 만들어 충돌한다.
- **SwiftUI 토큰·컴포넌트에 임시 새 이름(예: `AppSwiftUIColor`)을 붙이기:** 마지막에 모든 SwiftUI 화면의 이름을 다시 바꿔야 한다. 곧 지울 UIKit 쪽 이름을 바꾸는 편이 바뀌는 곳이 적다.
- **전환 기간에 `*FlowFeature` init으로 클로저 받기:** 흐름 Reducer가 최종 모양과 달라진다. 3단계에서 init을 다시 고쳐야 하고, Path·Destination에 넣을 수 없다. 대신 띄우는 쪽에서 전달용 `Reduce`를 덧붙인다.
- **배경 테마 검색을 온보딩·설정에 따로 두 벌 두기:** 같은 화면을 두 벌 관리해야 한다. 내 사진 테마처럼 TCA 화면을 UIKit Coordinator 두 곳에서 띄운다.
- **배경 테마 검색 썸네일에 `AsyncImage`:**
  - UI 테스트의 이미지 가짜 서버(`URLProtocol` 등록)가 `AsyncImage`의 세션에도 걸리는지 확인되지 않았다.
  - 지금 `RemoteImageLoader`의 캐시 동작도 바뀐다.
- **UI 테스트 화면 객체를 흐름 단계마다 만들기:** UIKit 상태에서 먼저 옮겨야 "옮기기만 해도 통과한다"를 증명할 수 있다. 이후 단계는 화면 객체만 고치면 된다.
- **0-2 시험 결과를 코드로 남기기:** 시험 코드는 최종 구조와 다르다. 결과만 문서로 남기고 브랜치는 버린다.
- **흐름 순서를 온보딩부터:** 온보딩은 공용 화면(배경 테마 검색, 내 사진 테마)과 창 루트를 함께 건드린다. 다른 흐름과 겹치지 않는 학습 흐름으로 방식을 먼저 굳힌다.

## 증명 (Proof)

- **단계마다:** 작업 순서의 "확인"과 공통 규칙(영향 suite, Unit·Integration, 해당 UI 테스트, MobileBuildMCP 스크린샷, 화면 진입 기록 비교)
- **마지막 단계(3-5):**
  - **남는 UIKit:** `grep -rl "^import UIKit" Danogotchi`의 결과가 spec "남는 UIKit" 표와 같다.
  - **빠진 패키지:**
    - `grep -rlE "^import (RxSwift|RxCocoa|RxRelay|SnapKit|Toast|IQKeyboardManagerSwift)" Danogotchi DanogotchiTests`의 결과가 0개다.
    - `Package.resolved`에 `RxSwift`, `SnapKit`, `Toast-Swift`, `IQKeyboardManager`가 없다.
  - **지운 화면 전환 코드:**
    - `grep -rnE "protocol Coordinator|\b(AppFlow|Main|Onboarding|Library|Quiz|Setting)Coordinator\b|\b(UINavigationController|UIHostingController|SceneDelegate)\b" Danogotchi`의 결과가 0개다.
    - `MailComposeView`의 `makeCoordinator()`와 그 안의 `Coordinator` 클래스는 `UIViewControllerRepresentable`이 delegate를 받는 SwiftUI 관례라 이 검사에서 뺀다.
    - `find Danogotchi -name "*.storyboard"`의 결과가 0개다.
  - **Info.plist:** `plutil -p Danogotchi/Info.plist`에 `UILaunchScreen`이 있고 `UISceneDelegateClassName`이 없다.
  - **테스트:**
    - `test -testPlan Unit`, `test -testPlan Integration`이 통과한다.
    - `test -only-testing:DanogotchiUITests -retry-tests-on-failure -test-iterations 2`가 통과한다. 테스트 43개이고, 이름은 1-1 이전과 같다.
  - **린트·포맷:** SwiftLint와 `swiftformat --lint .`가 통과한다. 허용 목록 밖 Feature 파일에 `import UIKit`을 넣으면 오류가 난다(직접 넣어 보고 되돌림).
  - **직접 확인:** MobileBuildMCP로 A1~A19 조작, 스크린샷, `screen:` 로그 비교
  - **비교 자료:** `docs/records/swiftui-migration.md`에 비교 자료 표의 항목이 모두 있다.

## (추가) 테스트 대응표

**규칙:**

- 새 테스트는 기존 테스트 함수 이름을 그대로 쓴다.
- 이름에 RxSwift·UIKit 개념이 들어 있거나 뜻이 바뀌는 테스트만 아래 "바뀌는 것"에 적는다.

| 기존 파일 (테스트 수) | 새 파일 | 단계 | 바뀌는 것 |
|---|---|---|---|
| `QuizViewModelTests` (7) | `QuizFeatureTests` | 2-1 | `newQuizInstanceStartsNewSessionAndUnansweredQuizStoresNothing`: 세션 ID·시각을 `uuid`·`date`로 고정해 확인 |
| `CompleteQuizViewModelTests` (3) | `CompleteQuizFeatureTests` | 2-1 | 없음 |
| `QuizCoordinatorTests` (5) | `QuizFlowFeatureTests` | 2-1 | 화면 타입·`modalPresentationStyle` 대신 State를 확인한다. 예: `startShowsQuizScreenAsRoot` → 초기 State에 퀴즈가 있다. `closeAsksForConfirmationInsteadOfFinishing` → 취소·파괴 역할 버튼의 `AlertState` |
| `LibraryViewModelTests` (2) | `LibraryFeatureTests` | 2-2 | `localBooksShowImmediatelyAndServerListIsFetchedOncePerScreen` → `localAndServerBooksShowAndServerListIsFetchedOncePerScreen`(읽기가 effect라 "바로"를 단언하지 않음) |
| `VocabBookDetailViewModelTests` (9) | `VocabBookDetailFeatureTests` | 2-2 | 없음 |
| `AddVocabViewModelTests` (5) | `AddVocabFeatureTests` | 2-2 | `editModeWithoutPartOfSpeechSelectsFirstSegment` → 이름 유지, 품사 선택 State 확인 |
| `PersistenceViewModelTests` (6) | `AddVocabFeatureTests` 2, `OnboardingInterestFeatureTests` 1, `VocabBookDetailFeatureTests` 1, `LibraryFeatureTests` 2 | 2-2, 2-4 | `libraryRefreshesOnMainWhenActiveBookChangesElsewhere` → `libraryRefreshesWhenActiveBookChangesElsewhere`(메인 스레드 보장은 Store가 함) |
| `SearchThemeViewModelTests` (6) | `SearchThemeFeatureTests` | 2-3 | `releasingViewModelCancelsPendingRequest` → `closingScreenCancelsPendingRequest`. `OnboardingFlowFeatureTests`에서 스택에서 빠질 때 effect가 취소되는지 확인 |
| `SearchThemeSavingTests` (4) | `SearchThemeFeatureTests` | 2-3 | `closingScreenDuringSaveDoesNotReportLateFailure`: 스택에서 빠질 때로 확인 |
| `WaterfallLayoutTests` (5) | `WaterfallColumnsTests` (2) | 2-3 | 유지: `itemsFillTwoColumnsAndEachGoesToShortestColumn`, `tallFirstColumnKeepsReceivingItemsOnlyWhenShorter`. 지움(UIKit 레이아웃 구조만 확인, SwiftUI에 해당 개념 없음): `missingDelegateFallsBackToDefaultHeight`(delegate 없음, 비율은 데이터에 있음), `visibleRectReturnsOnlyIntersectingItems`(`LazyVStack`이 맡음), `invalidateLayoutRecomputesWithNewHeights`(캐시 없음) |
| `OnboardingInterestViewModelTests` (7) | `OnboardingInterestFeatureTests` | 2-4 | 없음 |
| `EggSelectionViewModelTests` (4) | `EggSelectionFeatureTests` | 2-4 | 없음 |
| `OnboardingPetNameViewModelTests` (10) | `OnboardingPetNameFeatureTests` | 2-4 | 없음 |
| `SettingTabViewModelTests` (5) | `SettingFeatureTests` | 2-5 | 없음 |
| `PhotoThemeCoordinatorTests` (1) | `SettingFlowFeatureTests` | 2-5 | `settingMyPhotoPushesPhotoThemeScreen`: 화면 타입 대신 `path`에 photoTheme이 들어가는지 |
| `PetViewModelTests` (14) | `PetFeatureTests` | 3-1 | 없음 |
| `ExploreVocabViewModelTests` (10) | `ExploreVocabFeatureTests` | 3-2 | `activeBookChangeReloadsOnMain` → `activeBookChangeReloads` |
| `AppFlowCoordinatorTests` (2) | `AppFeatureTests` | 3-3 | `onboardingCompletionReplacesOnboardingWithMainFlow`: `phase`가 `.main`으로 바뀌는지 |
| `PetSpriteTests` 중 `CALayer` 4개 | `SpriteAnimationTests` | 1-3 | `animationStepsByCellAndRepeatsForever`, `stillRenderShowsOnlyGivenCellWithoutAnimation`, `renderingSameStateDoesNotRestartAnimation`, `changingClipReplacesAnimation` → 시각별 프레임 번호와 시작 시각 유지 규칙으로 확인 |
| `WeatherSpriteTests` 중 `CALayer` 3개 | `SpriteAnimationTests` | 1-3 | `animationStepsByCellAndRepeatsForever`, `renderingSameWeatherDoesNotRestartAnimation`, `changingWeatherReplacesAnimation` → 위와 같음 |

**합계:**

- 기존 RxSwift ViewModel 테스트 92개는 모두 새 테스트로 이어진다.
- 기존 Coordinator 테스트 8개도 모두 새 테스트로 이어진다.
- UIKit 레이아웃 테스트 3개는 지운다. 위 표에 이유를 적었다.

## 계획 변경 기록 (Deviations)
- **2026-12-18 v2.6.0 후속 변경 반영:** 3단계 PR(#59) 뒤 `develop/v2.6.0`에 들어간 #63~#77에서 이 문서와 달라진 것을, 해당 줄 아래에 "v2.6.0 후속 변경(#번호)" 메모로 적었다. 원래 계획과 기록은 지우지 않았다.
  - 글꼴: 고정 크기 토큰을 지우고 모든 화면이 글자 크기 설정을 따른다(#76).
  - 퀴즈 단계 이름: `unsavedAnswer`·`unsavedResult`(#66).
  - 테마 검색: 같은 검색어는 첫 쪽이 실패했을 때만 다시 실행한다(#67). 다음 쪽은 끝에서 더 당길 때도 다시 받는다(#77).
  - 화면 크기: `UIScreen.main` 대신 `ScreenSize`를 쓰고, `previewPixelSize`·`targetPixelSize`는 클로저다(#71).
  - 남는 UIKit: `AppEnvProvider`(#65), 이미지 처리 코드(#63, #72), UI 테스트 시드(#65)에서 UIKit을 없앴다.
  - `PrimaryFillButton` 비활성 색: SwiftUI 계층 스타일로 그린다(#69).
  - 테스트: `TestStore` 전체 검사가 기본이다(#74).
- **2026-12-15 3-5에서 계획과 달라진 것:**
  - **A1~A19 확인 방법:** 0-1과 같이 UI 테스트 43개를 하나씩 돌려 `screen:` 순서를 비교했다. UI 테스트가 다루지 않는 것(설정 → 배경 테마 → 내 사진 경로, A5, A15의 알림·Safari, A16)만 시뮬레이터에서 직접 조작했다. 결과는 `docs/records/swiftui-migration.md` "마이그레이션 뒤 비교"에 있다.
  - **A5:** 실패를 만드는 DEBUG 시드가 없어, 데이터 준비를 한 번 실패시키는 임시 코드로 확인하고 되돌렸다.
  - **확인하지 못한 것:** iOS 17(런타임 없음), iOS 26.5(`swift-collections` 문제), 메일 작성 화면(메일 계정 없음). A15의 "알림"은 앱 안의 알림창으로 확인했다.
  - **"후" 칸의 기준 커밋:** 3-4 커밋(`3d520aa`)이다. 리뷰에서 코드가 바뀌어도 다시 재지 않는다.
- **2026-12-15 3-4에서 계획과 달라진 것:**
  - **허용 목록 밖 `import UIKit` 하나(사용자 결정 대기):** `App/DI/AppEnvProvider.swift`가 문의 메일 본문의 기기·OS 버전에 `UIDevice`를 쓴다. 마이그레이션 전부터 있던 파일이고 화면 코드가 아니지만 spec "남는 UIKit" 표에 없다. Foundation에는 같은 값(`iPhone`·`iPad`)을 주는 API가 없어 그대로 두었다. spec 성공 기준의 `grep -rl "^import UIKit" Danogotchi`에는 이 파일이 하나 더 나온다. 표에 더할지, 값을 `AppDelegate`에서 읽어 넘길지는 사용자가 정한다.
    - v2.6.0 후속 변경(#65): `AppEnvProvider.swift`에서 UIKit을 없애 해결했다. 기기명은 `iPhone` 대신 `iPhone18,3` 같은 기기 식별자다(승인된 변경).
  - **`CardDisplayable`은 프로토콜만 지운다:** 받던 UIKit 셀이 없어져 프로토콜은 지우고, 단어 둘러보기와 단어장 상세 카드가 쓰는 `cardTitle`·`cardSubtitle`·`cardPartOfSpeech`는 `VocabDisplayInfo+Card.swift`에 남겼다.
  - **쓰는 곳이 없어진 코드:** `AppDIContainer`·`OnboardingDIContainer`의 전달용 접근자 3개와 `CrashReporter.recordInvariantViolation`(마지막으로 쓰던 `UIKitAppColor`가 없어짐)을 지웠다.
  - **`import UIKit`만 뺀 파일:** `AppBorder`·`AppRadius`·`AppSpacing`(`CGFloat`만 써서 `CoreGraphics`로 바꿈), `AppDependencies`, `AppDIContainer`, `PhotoThemeFeature`. `PhotoThemeFeature`는 자른 사진을 `UIImage`로 들고 있고, 다른 SwiftUI 화면처럼 `SwiftUI`가 다시 내보내는 타입을 쓴다.
    - v2.6.0 후속 변경(#63): `PhotoThemeFeature`는 이제 `CGImage`를 든다.
  - **펫 화면의 앱 복귀 새로 고침:** `didBecomeActiveNotification` 대신 캘린더·학습 통계처럼 `scenePhase`를 본다. Feature에 남은 `UIApplication` 사용과 `UIHostingController`를 말하던 주석이 없어진다. 펫 화면을 띄운 채 다른 앱에 다녀오면 `inactive` → `background` → `inactive` → `active`가 오는 것을 임시 로그로 확인했다.
  - **`closure_parameter_position`은 끈 채로 둔다:** 켜면 여러 줄 캡처 목록 뒤에 매개변수를 둔 두 곳(`QuizFeature`, `QuizFeatureTests`)이 걸린다. 주석만 고쳤다.
  - **린트 규칙의 패키지 이름:** `ui_framework_in_domain_core`·`presentation_lib_below`의 정규식에서 지운 패키지(`SnapKit`, `Toast`)를 뺐다.
  - **`Coordinator`라는 이름이 남는 곳:** `MailComposeView`의 `makeCoordinator()`·`Coordinator`(`UIViewControllerRepresentable`의 API 이름)와 Core Data의 `persistentStoreCoordinator`다. 화면 전환을 맡는 Coordinator는 없다.
  - **브랜치:** 3단계는 PR 하나라 3-4·3-5도 `refactor/swiftui-app`에 커밋한다.
- **2026-12-15 3-3에서 계획과 달라진 것:**
  - **시작 준비는 클라이언트 하나다:** `AppClient.start`가 데이터 준비 → 크래시 맥락 기록 → 학습 알림 재예약 → 온보딩 완료 확인을 전과 같은 순서로 하고, 처음 보일 흐름(`onboarding(hasSelectedTheme:)` 또는 `main`)을 돌려준다. `AppFeature`는 실패하면 한 번 보고하고 `failed`와 재시도 알림으로 간다. live 값은 `AppDIContainer.installLiveClients`가 넣는다.
  - **저장한 화면 모드는 `didFinishLaunching`에서 정한다:** `WindowAppearanceApplier`가 모드를 기억해, 연결된 scene의 창과 그 뒤에 보이는 창(`UIWindow.didBecomeVisibleNotification`)에 적용한다. 재시도할 때 다시 적용하지는 않는다(값이 그대로다).
  - **교차 전환은 온보딩 → 메인에만 건다:** `onboardingCompleted`를 0.3초 애니메이션과 함께 보낸다. 시작할 때의 `preparing` → 메인·온보딩은 전처럼 바로 보인다.
    - 동기 effect(`.send(_:animation:)`)로 보내면 상태가 애니메이션 밖에서 반영돼 전환이 즉시 일어났다. `.run` 안에서 보낸다.
    - 영상(30fps)으로 보면 메인은 0.3초에 걸쳐 나타나지만 온보딩 화면은 서서히 사라지지 않고 바로 빠진다(`NavigationStack`은 `opacity` 전환이 걸리지 않는다). 전에는 창 전체가 교차 전환됐다.
    - 이름 화면의 키보드가 내려가는 동안 메인의 아래 버튼이 키보드 위로 밀려 올라갔다가 내려와서, 단어 둘러보기의 버튼 줄에 `ignoresSafeArea(.keyboard)`를 걸었다.
  - **이름 화면의 화면 진입 기록:** 온보딩이 메인으로 바뀔 때 SwiftUI가 `NavigationStack`의 이름 화면을 한 번 더 만들었다 지워서 `OnboardingPetNameViewController` 기록(Amplitude 화면 조회 포함)이 메인 뒤에 한 번 더 남았다. 상태를 그대로 두고 화면만 빼도, 애니메이션을 꺼도 같았다. 이름 화면은 기록하기 전에 앱이 아직 온보딩 단계인지 루트 Store에서 읽는다(`OnboardingFlowView.isActive`). `.task`로 미뤄 취소를 확인하는 방법은 통하지 않았다.
  - **Store와 컨테이너는 `AppDelegate`가 든다:** 둘 다 `lazy`다. 컨테이너는 UI 테스트 초기화 뒤 `didFinishLaunching`에서, Store는 루트 화면이 처음 읽을 때 만들어진다(실행 순서는 0-2 (f)에서 확인한 `didFinishLaunching` → scene 연결 → 루트 View).
  - **UI 테스트 지원:** 초기화·시드는 `DanogotchiApp.init`이 아니라 `didFinishLaunching`에서 컨테이너를 만든 직후에 부른다(시드가 컨테이너를 쓴다). 학습 통계 바로 시작은 `AppFeature` 초기 상태로 바꾸지 않고, 전처럼 `StudyStatsFlowView`를 루트로 띄운다(`UITestingSupport.studyStatsStore`). 메인을 아래에 두면 준비하지 않은 저장소를 단어 둘러보기가 읽고 화면 진입 기록도 달라지기 때문이다.
  - **씬 상태 기록:** `SceneDelegate`가 남기던 `scene: active`·`foreground`·`background`는 `AppDelegate`가 `UIScene` 알림을 받아 남긴다.
  - **화면 크기 값:** `AppView`가 받는 자르기 비율과 배경 최대 픽셀은 전처럼 `MainDIContainer`·`SettingDIContainer`에서 읽는다. 쓰는 곳이 없어진 `AppDIContainer.makeOnboardingDIContainer`, `attach(window:)`, `OnboardingDIContainer.screenAspectRatio`는 지웠다.
  - **`forwarding`:** 마지막으로 쓰던 `AppFlowCoordinator`가 없어져 `Reducer+Forwarding.swift`도 지웠다.
  - **`scenePhase`:** SwiftUI `App` 아래에서는 캘린더가 앱 복귀 때 `inactive` → `active`를 받는다(임시 로그로 확인). 3-1에서 적은 "캘린더·학습 통계가 돌아올 때 새로고침하지 않는다"는 이 단계에서 없어졌다. 펫 화면은 `didBecomeActiveNotification`을 그대로 쓴다.
  - **창 개수:** `UISceneConfigurations`를 지운 뒤 실행 중인 앱의 scene에는 `UIWindow`가 하나다(lldb로 확인).
  - **다크로 저장한 뒤 다시 실행(A15):** 30fps 영상에서 런치 화면(시스템 모드를 따라 라이트)이 곧바로 다크 화면으로 넘어가고, 앱이 라이트로 그려진 프레임은 없다. 단어 카드는 버튼보다 한 프레임 늦게 보인다(단어를 effect로 읽는다).
  - **테스트:** `AppFlowCoordinatorTests` 2개를 `AppFeatureTests` 2개로 옮겼다(준비 실패를 한 번 보고하고 재시도 알림, 재시도하면 다시 준비 / 온보딩 완료가 메인으로 바꿈). `WindowAppearanceApplierTests`는 scene에 붙은 창과 나중에 보이는 창으로 다시 썼다(1 → 2개). `LiveClientsTests`에 `appClient`를 더했고, 디스크 저장소를 열지 않도록 준비가 첫 단계에서 실패하는 컨테이너를 쓴다.
- **2026-12-15 3-2에서 계획과 달라진 것:**
  - **iOS 17 경로는 확인하지 못했다:** iOS 17 런타임과 기기를 구하지 못했다(설치된 런타임은 26.5, 27.2). 가운데 벌로 옮기는 때를 0.35초 뒤로 잡는 iOS 17 경로는 코드만 있고 실행해 보지 않았다. 사용자에게 알린다.
  - **카드 페이저는 따로 둔 컴포넌트다:** `WordCardPager`(`Feature/ExploreVocab/Components/`)가 카드 id 배열과 카드 만드는 클로저를 받는다. 단어 구성이 바뀌면(id 배열이 달라지면) 가운데 벌의 첫 카드로 돌아간다. 한 장이면 넘기지 않는다.
  - **메뉴 버튼:** `ExploreVocabFeature`는 `menuButtonTapped(Menu)`를 받아 `delegate(.menuTapped)`로 넘기고, `MainFeature`가 destination을 연다. 이미 연 것이 있으면 다시 열지 않는다.
  - **닫은 뒤 새로고침:** destination을 닫을 때(각 흐름의 `delegate(.close)`, 퀴즈의 `delegate(.finished)`) `explore.refresh`를 보낸다. 화면 기록은 `fullScreenCover(onDismiss:)`가 남긴다.
  - **카드 섞기:** 단어 구성이 같으면 지금 순서를 지키고, 달라졌을 때만 `withRandomNumberGenerator`로 섞는다(전과 같은 규칙).
  - **접근성 트리에서 달라진 것:** 위·아래 이웃 카드의 버튼과 글자가 화면 밖 좌표로 트리에 있다. 전에 컬렉션 뷰가 내던 "수평 스크롤 막대" 요소 2개는 없다. 펫 버튼의 이미지는 꾸밈 이미지로 두어 라벨이 전처럼 비어 있다. 학습하기 버튼의 학사모 이미지는 `accessibilityHidden`을 붙였지만 자동화 트리에는 따로 보인다.
  - **가려진 동안 단어 카드를 접근성 트리에서 뺀다:** `fullScreenCover`는 UIKit `present`와 달리 아래 화면을 트리에 남긴다. 그대로 두면 나의 단어장 상세에서 "이 단어가 없다"를 보는 UI 테스트(`test_saveToggleReflectsInMyBook`)가 아래 카드의 글자를 찾아 실패한다. destination이 있는 동안 카드 페이저에만 `accessibilityHidden`을 건다. 화면 전체에 걸면 다크로 바꾸고 닫은 직후 XCUITest의 설정 버튼 탭이 먹지 않았다(`test_appearanceSegmentFitsInRowAndKeepsSelection`가 3번 모두 실패, 좌표로 누르는 AXe 탭은 정상). 원인은 밝히지 못했고, 버튼은 숨기지 않는 것으로 피했다. 화면 객체와 UI 테스트는 고치지 않았다.
  - **퀴즈 화면 진입 기록:** 학습 완료에서 새 퀴즈로 돌아올 때의 `QuizViewController` 기록을 `fullScreenCover(onDismiss:)` 대신 퀴즈 세션 id가 바뀔 때 남긴다. `QuizFlowFeature.State.isFinished`는 지웠다. 흐름이 `MainFeature`의 destination이 된 뒤로는 끝낼 때 상태가 바로 없어져 View가 `isFinished`를 읽지 못했고, 닫을 때 기록이 한 번 더 남았다.
  - **카드 넘김 확인:** 시뮬레이터(iPhone 17 / iOS 27.2)에서 단어 20개로 빠르게 쓸어 위로 45번, 아래로 25번 넘겼다. 매번 한 장씩 넘어가고 20장을 지나면 첫 카드로 이어지며(양방향), 멈춘 뒤 보이는 카드의 위치는 같다. 1초에 350pt를 끄는 느린 드래그는 22번 중 3번 제자리로 돌아왔다(화면 절반을 넘지 않는 드래그). 전 화면에서 같은 드래그가 어땠는지는 비교하지 못했다. 단어가 한 장일 때는 실행해 보지 못했다.
  - **카드 모양:** `Material`로 바꾼 카드는 전의 블러보다 조금 더 불투명하다(spec에서 받아들인 차이). 버튼과 카드의 위치·크기는 같다.
  - **닫히는 화면이 보내던 `disappeared`:** 캘린더·학습 통계 View가 `onDisappear`에서 `disappeared`를 보내면, 흐름이 `MainFeature`의 destination이 된 뒤로는 상태가 없어진 다음에 액션이 와서 TCA가 런타임 경고를 냈다(2단계에서도 학습 통계에서 뒤로 갈 때 같은 경고가 났다). View는 더 보내지 않는다. 닫히거나 스택에서 빠지는 화면의 effect는 TCA가 취소한다. 캘린더가 학습 통계에 가려질 때는 `StudyStatsFlowFeature`가 `calendar.disappeared`를 보내 전처럼 읽던 것을 멈춘다. `StudyStatsFeature`의 `disappeared`는 지웠다(단어 목록으로 가릴 수 있는 것은 읽기가 끝난 뒤뿐이다).
  - **테스트:** `ExploreVocabViewModelTests` 10개를 `ExploreVocabFeatureTests`로 옮기고 테마 이미지 전달과 메뉴 전달 2개를 더했다(12개). `MainFeatureTests` 2개를 새로 만들었다. `AppFlowCoordinatorTests`는 메인 흐름의 창 루트가 `UIHostingController<MainView>`인지 본다. `AppDIContainerTests`에서 `makeExploreVocabViewModel` 줄을 지우고 `LiveClientsTests`에 `exploreVocabClient`를 더했다.
- **2026-12-15 3-1에서 계획과 달라진 것:**
  - **브랜치:** 3단계 전체를 `refactor/swiftui-app` 하나로 한다(2단계 브랜치 위).
  - **날씨 유스케이스는 요청마다 새로 만든다:** `PetClient.live`가 유스케이스 대신 만드는 클로저를 받는다. 전에는 화면을 열 때마다 `DeviceLocationProvider`를 새로 만들었는데, 클라이언트는 앱에 하나라 그대로 나눠 쓰면 위치 요청이 끝나기 전에 화면을 다시 열 때 "요청 진행 중" 오류가 난다.
  - **엔티티에 `Equatable`:** `Pet`, `PetState`, `PetDisplayInfo`. `PetFeature.State`를 `TestStore`로 비교하려면 필요하다.
  - **다시 활성화될 때의 새로고침:** `scenePhase` 대신 `UIApplication.didBecomeActiveNotification`을 받는다. `UIHostingController`로 띄운 화면에서는 앱이 백그라운드에 갔다 와도 `scenePhase`가 바뀌지 않아 새로고침이 일어나지 않았다(날씨 조회 로그로 확인). 알림으로 바꾼 뒤에는 돌아올 때 조회가 한 번 더 일어난다. 같은 방식으로 `scenePhase`를 쓰는 캘린더·학습 통계는 이 전환 전부터 그랬고, 앱 진입점을 SwiftUI로 바꾸는 3-3에서 다시 확인한다.
  - **펫 정보를 받기 전:** 이름·수치·버튼을 그리지 않고 날씨 배경과 닫기 버튼만 그린다. 전에는 빈 라벨과 버튼이 있었지만 조회가 화면이 뜨는 중에 끝나 보이지 않았다. 펫이 없는 상태로는 메인에 들어올 수 없다.
  - **스크롤 영역:** `ScrollView`에 `clipped()`를 붙여 내용이 상단 바와 홈 인디케이터 아래로 지나가지 않게 했다. 전 화면이 스크롤 뷰를 안전 영역에 맞춰 두었기 때문이다.
  - **하트 크기:** 칸은 20pt지만 UIKit 이미지 뷰가 실제로 그리던 하트는 16pt라 그 값으로 그린다.
  - **날씨 식별자:** 스프라이트는 꾸밈 이미지라 접근성 트리에 없다. `pet.weather.<종류>`는 같은 자리의 빈 `Color`에 붙인다.
  - **`PetCareStat` 색:** `uiColor`를 `Color`를 돌려주는 `color`로 바꿨다. UIKit에서 쓰던 곳이 이 화면뿐이다.
  - **접근성 트리에서 달라진 것:** 체력 요소(라벨 "체력", 값 "40 중 N")가 트리에 잡힌다. 전에는 하트 바의 너비가 0이라 잡히지 않았다. 닫기 버튼의 틀은 36pt에서 26.7pt로, 이름 라벨의 틀은 화면 너비에서 글자 너비로 바뀐다. 수치 줄과 경험치 요소 안의 글자가 자동화 트리에 따로 보인다.
  - **테스트:** `PetViewModelTests` 14개를 `PetFeatureTests`로 옮기고 닫기 전달 1개를 더했다(15개). 부활은 `reviveTapped`로 알림을 띄운 뒤 확인을 보내는 순서로 확인한다. `AppDIContainerTests`에서 `makePetViewModel` 줄을 지우고 `LiveClientsTests`에 `petClient`를 더했다.
  - **CPU:** 펫 화면을 연 채 20초 동안 앱이 쓴 CPU 시간(`ps`의 누적 시간, 시뮬레이터 iPhone 17 / iOS 27.2, Debug)은 전 0.09~0.11초, 후 0.45~0.53초다(맑음, 비, 사망 상태 각 한 번). 코어 하나의 0.5%에서 2.5%쯤으로 늘었다. 스프라이트는 이미 `TimelineView(.animation(minimumInterval:))`로 프레임 간격에 맞춰 다시 그린다. Instruments와 실제 기기로는 재지 않았다.
  - **확인:** 전환 전과 후를 같은 조작으로 찍었다(`petshots.sh`: 기본, 스크롤, 레벨 +1, 비, 밥주기 뒤, 레벨업 가능, 사망, 부활 알림, 부활 뒤, 닫은 뒤 × 라이트·다크). 이름·기분·경험치·수치 줄·버튼의 위치가 같다. 남은 픽셀 차이는 닫기 버튼 글리프, 하트 0.7pt, 글자 1px 이내, 움직이는 스프라이트의 프레임이다. `PetUITests` 5개가 재시도 없이 통과하고 `screen:` 순서가 기준과 같다.
- **2026-12-15 2-6에서 계획과 달라진 것:**
  - **학습한 단어 목록은 Reducer가 없다:** `Path`의 `words`는 `@ReducerCaseIgnored`로 단어 배열만 든다. `StudyStatsWordListView`는 그대로 두고, 단어 누름과 닫기는 흐름의 `wordTapped`·`closeButtonTapped`로 보낸다.
  - **단어 상세는 `@Presents`가 아니다:** 자식 Reducer가 없어서 `wordDetail: WordDetail?`(단어, 그날 풀이만 보는지)을 `sheet(item:)`에 binding으로 넘긴다.
  - **"전환 중이거나 이미 띄운 것이 있으면 무시":** Reducer는 전환 중인지 모른다. 대신 이미 띄운 화면을 다시 띄우지 않는다. 단어 상세가 떠 있으면 모든 이동을 무시하고, 학습 통계는 스택이 비었을 때만, 학습한 단어는 맨 위가 단어 목록이 아닐 때만 push한다.
  - **바로 시작(`STUDY_STATS_UI_TEST`):** 흐름 화면이 창 루트라 닫기를 눌러도 닫히지 않는다(전에는 빈 화면이 남았다). 이 인자를 쓰는 테스트는 닫기를 누르지 않는다. `SceneDelegate`가 들고 있던 테스트용 `MainCoordinator`를 지웠다.
  - **접근성 트리에서 달라진 것:** 단어 상세 시트가 떠 있는 동안 `PopoverDismissRegion`(라벨 "팝업 닫기") 요소가 하나 더 있다.
  - **테스트:** `StudyStatsFlowFeatureTests` 5개를 새로 썼다(학습 통계·단어 목록을 한 번만 push, 캘린더와 단어 목록의 단어 상세 구분, 상세가 떠 있을 때 이동 무시, 세 화면의 닫기 전달).
  - **확인:** 전환 전과 후를 같은 조작으로 찍었다(`calshots.sh`: 캘린더, 날짜 선택, 그날 단어 상세, 학습 통계, 뒤로, 바로 시작한 캘린더·학습 통계·학습한 단어·단어 상세 × 라이트·다크). 스크롤하지 않은 화면은 요소 위치가 모두 같고, 학습 통계는 픽셀까지 같다. `CalendarUITests`·`StudyStatsUITests`·`ExploreNavigationUITests` 16개가 재시도 없이 통과하고 `screen:` 순서가 0-1 기준과 같다.
- **2026-12-15 2-5에서 계획과 달라진 것:**
  - **메일·Safari는 `@Presents`가 아니다:** 자식 Reducer가 없어서 `SettingFlowFeature.State`의 `mailBody: String?`과 `isPrivacyPolicyPresented`를 binding으로 띄운다. 알림만 `@Presents`다. 알림 설정 실패 알림은 `SettingFeature`가, 메일 알림은 `SettingFlowFeature`가 띄운다.
  - **메뉴 동작은 흐름이 한다:** `SettingFeature`는 누른 메뉴를 delegate로 넘기기만 한다. 문의 메일 본문도 흐름이 `SettingClient.mailBody`로 받는다.
  - **`SettingClient`:** 읽기(`appVersion`, `isReminderEnabled`, `appearanceMode`, `mailBody`)는 바로 부르고, `setReminderEnabled`(학습 기록을 viewContext로 읽음)·`setAppearanceMode`(창에 적용)·`canSendMail`은 `@MainActor`라 effect에서 부른다. 읽기를 바로 불러서 화면이 뜨는 첫 프레임부터 스위치와 화면 모드가 저장값이다.
  - **개인정보 처리방침:** `fullScreenCover`로 띄운다. 전에도 전체 화면이었고 닫으면 `SettingTabViewController`를 다시 기록했다(`onDismiss`에서 기록). 왼쪽 끝을 쓸어 닫는 동작이 남는지는 확인하지 않았다.
  - **메일을 보낸 뒤:** 작성 화면이 닫힌 뒤(`sheet(onDismiss:)`)에 "메일 전송 성공" 알림을 띄운다(`isMailSent`). 전에도 dismiss가 끝난 뒤에 띄웠다. 임시 저장·취소 때 남기던 디버그 로그는 옮기지 않았다.
  - **앱스토어 링크:** TCA의 `openURL` 의존성으로 연다(View의 `openURL` 환경값 대신, 테스트에서 주소를 본다).
  - **`AlertState.notice`:** 제목을 받을 수 있게 했다(기본값 "알림").
  - **`AppearanceMode.icon`(`UIImage`)을 `symbolName`으로 바꿨다:** 쓰던 곳이 지운 화면뿐이다.
  - **화면에서 달라진 것:** 행마다 구분선 두께(1/3pt)만큼 높아 맨 아래 행이 2pt 아래에 있다. 세그먼트 높이가 31pt다(전 32pt). 스위치·화면 모드·앱 버전 행은 눌러도 눌림 표시가 없다(전에는 잠깐 선택됐다 풀렸다).
  - **접근성 트리에서 달라진 것:** 스위치에 라벨 "학습 알림"이 붙는다. 스위치·화면 모드·앱 버전 행은 식별자만 있는 컨테이너다(전에는 행 라벨·값이 있었다). 머리글에 제목 trait가 붙는다. 세그먼트 안 이미지의 라벨이 심벌 이름이다(세그먼트 버튼 라벨은 그대로 "시스템"·"라이트"·"다크"). Safari가 떠 있는 동안 아래 설정 화면 요소가 트리에 남는다. 그래서 화면 객체 `SettingScreen.browserDone`이 `setting.close`(라벨이 같은 "닫기")를 빼고 찾게 했다(테스트 본문과 단언은 그대로).
  - **테스트:**
    - `SettingFeatureTests` 5개: 옮긴 것 4, 더한 것 1(메뉴·닫기 전달). `sectionsFollowCategoryOrderAndVersionComesFromEnvironment`는 `versionComesFromEnvironment`가 됐다. 섹션은 View가 `SettingMenu.Category.allCases`를 그대로 그려서 Reducer에 볼 것이 없다.
    - `SettingFlowFeatureTests` 9개: 옮긴 것 2(`selectingMenuEmitsActionAndOnlyInquiryBuildsMailBody`, `settingMyPhotoPushesPhotoThemeScreen`), 더한 것 7(메일 계정 없음 안내, 보낸 뒤 알림 시점, 취소·실패, 앱스토어·개인정보 처리방침, 테마 저장 뒤 pop, 내 사진 저장 뒤 루트로, 닫기 전달).
    - 유스케이스 더블은 `SettingTestSupport.swift`로 옮겨 두 테스트가 함께 쓴다. `AppDIContainerTests`에서 `makeSettingTabViewModel` 줄을 지웠고 `LiveClientsTests`가 `settingClient`를 본다.
  - **확인:**
    - 전환 전과 후를 같은 조작으로 찍었다(`setshots.sh`: 목록, 메일 안내 알림, 화면 모드 2종, Safari × 라이트·다크). 식별자가 있는 요소의 x 위치와 크기가 같다.
    - `SettingUITests` 5개와 `ExploreNavigationUITests`가 통과하고 `screen:` 순서가 0-1 기준과 같다. 직접 조작한 경로(설정 → 배경 테마 → 내 사진 → 뒤로 → 뒤로 → 닫기)도 같다.
    - 직접 조작으로 본 것: 내 사진 저장 뒤 설정 목록으로, 검색 테마 저장 뒤 설정 목록으로, 개인정보 처리방침을 두 번 열고 닫기, 알림 설정 저장을 일부러 실패시켰을 때 알림이 뜨고 스위치가 되돌아오기.
    - **확인하지 못한 것:** 메일 작성 화면(시뮬레이터에 메일 계정이 없다), 앱스토어 열기(시뮬레이터에 App Store가 없다).
- **2026-12-15 2-4에서 계획과 달라진 것:**
  - **클라이언트는 `OnboardingClient` 하나다:** 관심 주제·펫 이름·흐름이 함께 쓴다(`selectInterest`, `createPet`, `isComplete`, `reportError`). 알 선택은 의존성이 없다. 첫 화면을 정하는 `hasSelectedTheme`은 `AppFlowCoordinator`가 읽어 `OnboardingFlowFeature.State(hasSelectedTheme:)`에 넘긴다.
  - **내 사진 테마를 저장한 뒤:** 저장 delegate를 받으면 화면만 닫고(`isPhotoThemeSaved`), `fullScreenCover(onDismiss:)`가 보내는 `photoThemeDismissed`에서 다음 갈래를 확인한다. 닫히기 전에 알 선택을 push하면 `screen:` 순서가 기준(SearchTheme → EggSelection)과 뒤바뀐다. UIKit도 dismiss가 끝난 뒤에 넘어갔다.
  - **`PhotoThemeView` 제목:** `navigationBarTitleDisplayMode(.inline)`을 붙였다. SwiftUI `NavigationStack`의 첫 화면이 되면 큰 제목으로 나온다.
  - **펫 만들기:** 클라이언트 호출이 effect라 `isSaving`을 두고, 만드는 중에 완료를 다시 눌러도 한 번만 만든다.
  - **알 칸:** `Button`이고 준비중 칸은 `disabled`다(누르면 아무 일도 없다, 전과 같다). 기본 버튼 스타일은 비활성 칸을 한 번 더 흐리게 해서 아무것도 바꾸지 않는 `EggButtonStyle`을 쓴다. Reducer도 준비중 칸을 고르지 않는다.
  - **뒤로 가기:** 내비게이션 바를 숨긴 화면은 SwiftUI에서도 왼쪽 끝을 쓸어 뒤로 가지 못한다(iOS 27.2에서 확인, 전과 같다).
  - **접근성 트리에서 달라진 것:** 관심 주제 칸과 알 칸이 `Button`이다(전에는 식별자만 있는 셀, 알 칸은 `StaticText`). 라벨·식별자·선택 trait는 같다. 관심 주제 목록이 `collectionView`가 아니라서 화면 객체 `OnboardingInterestScreen.firstTopic`의 쿼리 종류를 바꿨다. 내 사진 테마가 떠 있는 동안 아래 배경 테마 검색 요소가 트리에 남는다.
  - **지운 것:** 계획에 적은 것에 더해 `OnboardingInterestItem`(State가 고른 주제만 든다). `EggItem`은 그대로 쓴다. `OnboardingDIContainer`에는 `installLiveClients`, `makeOnboardingProgressUseCase`, `screenAspectRatio`만 남았다.
  - **테스트:**
    - 옮긴 것: `OnboardingInterestFeatureTests` 8(`PersistenceViewModelTests`의 1개 포함, 그 파일은 지웠다), `EggSelectionFeatureTests` 4, `OnboardingPetNameFeatureTests` 10. 실제 유스케이스를 인메모리 Core Data에 올리는 `OnboardingTestEnvironment`(`OnboardingTestSupport.swift`)를 함께 쓴다.
    - `selectionWhileDownloadingIsIgnored`는 받는 중인 State에서 시작한다(effect가 끝나는 시점에 기대지 않는다). `emptyInputShowsNoGuidanceAndLocksDone`은 방출 횟수 대신 값만 본다(State에서 계산하는 값이라 방출이 없다).
    - `OnboardingFlowFeatureTests` 10개를 새로 썼다. 스택에서 빠질 때 배경 테마 검색의 요청이 취소되는지도 여기서 본다(2-3에서 넘긴 것).
    - `AppFlowCoordinatorTests.onboardingCompletionReplacesOnboardingWithMainFlow`는 `OnboardingCoordinator` 없이 `switchToMainScene()`을 불러 확인한다.
    - `AppDIContainerTests`에서 온보딩 `make*ViewModel` 3줄을 지웠다. `LiveClientsTests`가 `onboardingClient`를 본다.
  - **확인:** 전환 전과 후를 같은 조작으로 찍었다(`onbshots.sh`: 관심 주제 3종, 내 사진, 알 선택 3종, 펫 이름 3종 × 라이트·다크). 식별자가 있는 요소의 위치와 크기가 같다. `OnboardingFlowUITests`·`PhotoThemeOnboardingUITests` 8개가 재시도 없이 통과하고 `screen:` 순서가 0-1 기준과 같다.
- **2026-12-15 2-3에서 계획과 달라진 것:**
  - **다음 쪽을 읽는 조건:** 끝 근처 항목의 `onAppear`를 쓰지 않는다. iOS 27.2에서 `LazyVStack`이 화면 아래 480pt쯤까지 칸을 미리 만들고 `onAppear`도 부른다. 그대로 두면 스크롤하기 전에 둘째 쪽을 읽어 `test_scrollingThemeResultsLoadsNextPage`의 단언과 어긋난다. `WaterfallColumns`가 목록 내용의 아래 끝을 스크롤 좌표로 재서(`PreferenceKey`), 화면 아래 100pt 안으로 들어올 때마다 한 번 `onEndReached`를 부른다. UIKit 화면이 쓰던 조건과 같다.
    - v2.6.0 후속 변경(#77): 끝에서 20pt 넘게 더 당길 때도 한 번 신호를 보낸다. 전에는 다음 쪽이 실패하면 목록 끝에 머무는 동안 다시 받을 방법이 없었다. 실패 알림이 떠 있으면 요청하지 않는다(`SearchThemeFeature`의 `endReached`).
  - **`WaterfallColumns`:** `ScrollView`까지 포함한다(열 폭을 알아야 높이를 계산해 짧은 열을 고를 수 있다). 열 배치 함수는 `columns(heights:spacing:count:)`다. 칸은 `LazyVStack` 두 개에 나눠 놓는다.
  - **검색어가 바뀌면 목록을 새로 만든다:** `id(store.query)`를 붙였다. 없으면 새 검색 결과가 이전 스크롤 위치에서 보인다(UIKit은 맨 위로 돌아갔다).
  - **`SearchThemeClient`:** `makeSearchThemeClient()`는 `AppDependencies`에 두고 `installLiveClients`가 설치한다(온보딩·설정 공용이라 내 사진 테마와 같은 자리).
  - **Coordinator:** `SearchThemeViewControllerDelegate`가 없어져 `didSelectTheme`·`didTapMyPhoto`는 전달용 클로저가 부른다. `didTapMyPhoto`는 `PhotoThemeCoordinatorTests`가 불러서 internal로 둔다.
  - **고른 사진:** 검색어를 바꿔도 고른 사진은 그대로 남는다(UIKit 화면과 같은 동작).
  - **접근성 트리에서 달라진 것:** 사진 칸이 `Button`이다(전에는 식별자만 있는 셀). 고른 칸에 `isSelected` trait를 붙였다. 설정에서 연 화면의 내 사진 버튼 라벨이 "내 사진으로 지정"이다(전에는 심벌 이름). 목록이 `collectionView`가 아니라 `scrollView`라 화면 객체 `SearchThemeScreen`의 `results`·`firstResult` 쿼리 종류를 바꿨다(식별자와 테스트 본문은 그대로).
  - **지운 것:** 계획에 적은 파일에 더해 `UICollectionView+Extension.swift`(빈 결과 문구를 붙이던 확장, 이 화면만 썼다).
  - **테스트:**
    - `SearchThemeFeatureTests` 12개: 옮긴 것 10, 더한 것 2(같은 id는 처음 것만 남김, 내 사진 버튼 전달).
    - 화면을 닫을 때의 두 테스트(`closingScreenCancelsPendingRequest`, `closingScreenDuringSaveDoesNotReportLateFailure`)는 `Store`를 해제해 확인한다. 지금은 Coordinator가 `Store`를 화면과 함께 해제한다. 스택에서 빠질 때의 확인은 온보딩 흐름을 만드는 2-4에서 더한다.
    - `WaterfallColumnsTests` 2개는 열마다 들어간 항목 번호를 본다.
  - **확인:** 전환 전과 후를 같은 조작으로 찍었다(`themeshots.sh`: 온보딩의 빈 결과·결과·고르기·풀기·스크롤·입력·새 검색, 설정의 결과·고르기 × 라이트·다크). 식별자가 있는 요소의 위치와 크기가 같다. `OnboardingFlowUITests`·`PhotoThemeOnboardingUITests`·`SettingUITests` 13개가 통과하고 `screen:` 순서가 0-1 기준과 같다. 설정 → 배경 테마 → 내 사진 → 뒤로 → 뒤로 → 닫기도 기준과 같다.
- **2026-12-15 2-2에서 계획과 달라진 것:**
  - **클라이언트의 `live`:** `LibraryClient`, `VocabBookDetailClient`, `AddVocabClient`는 유스케이스를 받아 클라이언트를 만드는 `static func live(...)`를 클라이언트 파일에 둔다. `LibraryDIContainer.installLiveClients`와 테스트가 같은 함수를 쓴다. 테스트는 인메모리 Core Data 위의 실제 유스케이스로 Reducer를 본다.
  - **`LibraryFeature`의 읽기:** 목록 읽기는 진행 중인 읽기를 취소하고 새로 시작한다. 서버 목록이 오기 전에 시작한 읽기가 뒤늦게 목록을 덮어쓰지 않는다. 학습중 변경 구독은 `appeared`에서 바로 만든다.
  - **학습하기를 단어 읽는 중에 누른 경우:** `VocabBookDetailFeature.State.pendingActive`에 담아 두고, 단어가 오면 그 단어로 학습중을 바꾼다(서버를 한 번만 읽는 기존 동작).
  - **수정·삭제 메뉴:** `confirmationDialog`를 화면이 아니라 메뉴를 연 카드에 붙인다(`menuVocabID`). iOS 26부터 메뉴가 붙인 뷰를 가리키는 팝오버로 뜨고 "취소" 버튼이 없다(바깥을 눌러 닫는다). 그 전 버전은 지금처럼 아래에서 올라온다.
  - **뒤로 버튼:** `minimalBackButton()`(`Feature/Common`)을 두었다. `toolbarRole(.editor)`는 iOS 26부터 제목을 왼쪽에 붙이므로 그 아래 버전에서만 쓴다. 뒤로 버튼의 접근성 라벨은 "뒤로"가 아니라 앞 화면 제목이다.
  - **알림:** 제목 "알림"과 "확인" 버튼 하나인 알림은 `AlertState.notice(_:)`(`Feature/Common`)로 만든다. `QuizFlowFeature`의 시작 실패 알림도 이걸 쓴다.
  - **모양이 달라진 것:**
    - 단어장 목록 제목이 시스템 큰 제목이라 글자가 크고 카드가 23pt쯤 아래에서 시작한다(계획대로).
    - 단어 추가의 품사 선택은 기본 모양 segmented `Picker`다(높이 32pt, spec 우려사항 13).
    - 카드의 아이콘에는 `imageScale(.large)`를 붙여 UIKit system 버튼이 그리던 크기와 맞췄다.
  - **접근성 트리에서 달라진 것:** 정답률 "N%"가 요소 하나로 나온다. 스크롤 표시 요소가 없다. UI 테스트 단언은 바꾸지 않았다.
  - **테스트:**
    - `TestStore`를 `exhaustivity = .off`로 쓰고, 받은 액션을 반영하며 기다리는 `TestStore.waitUntil`(`DanogotchiTests/TestStore+WaitUntil.swift`)을 두었다.
      - v2.6.0 후속 변경(#74): 이제 전체 검사가 기본이다. `waitUntil`은 응답 순서가 정해지지 않아 `.off`로 남긴 구간(`LibraryFeatureTests`, `VocabBookDetailFeatureTests`)에서만 쓴다.
    - 옮긴 것: `LibraryFeatureTests` 4, `VocabBookDetailFeatureTests` 10, `AddVocabFeatureTests` 7. 더한 것: 서버 목록을 받는 중에 나타나면 다시 읽지 않음, 목록의 delegate 전달, 단어를 받기 전에 누른 학습하기, 메뉴 구성(직접 쓴 단어에만 "수정하기"), `LibraryFlowFeatureTests` 4.
    - `PersistenceViewModelTests`에는 온보딩 테스트 하나만 남았다(2-4에서 옮긴다).
    - `AppDIContainerTests`에서 `LibraryDIContainer`의 `make*` 호출을 지웠다. `LiveClientsTests`가 세 클라이언트를 본다.
  - **`PetCareStat` 색:** 1-2 기록에 2-2에서 더한다고 적었지만 단어장 화면은 쓰지 않는다. 캐릭터 화면을 옮기는 3-1에서 더한다.
  - **확인:** 전환 전과 후를 같은 조작으로 찍었다(`libshots.sh`: 목록, 상세, 저장, 메뉴, 추가, 수정, 토스트 × 라이트·다크). 위에 적은 것 말고는 식별자가 있는 요소의 위치와 크기가 같다. `VocabBookFlowUITests`·`VocabBookEditUITests` 4개가 통과하고 `screen:` 순서가 0-1 기준과 같다.
- **2026-12-15 2-1에서 계획과 달라진 것:**
  - **컨테이너를 프로세스에서 한 번만 만든다:** `SceneDelegate`가 `AppDIContainer`를 static으로 들고, 씬이 다시 연결되면 다시 쓴다(`attach(window:)`로 화면 모드를 적용할 창만 바꾼다). `QuizClient`가 `viewContext`로 쓰기 시작해서, 클라이언트와 UIKit 화면이 같은 Core Data 스택을 보게 했다. 1-4의 `didInstallClients`와 `shortcut:` 주석은 없어졌다. 씬 재연결은 재현하지 못했다.
  - **`QuizClient`:** 엔드포인트는 `record`, `commit`, `refreshReminder`, `startQuiz`, `reportError`다. `viewContext` 저장소를 쓰는 넷은 `@MainActor` 클로저다.
  - **UI 테스트용 저장 실패:** `EarnExperienceUseCase`를 퀴즈마다가 아니라 앱 시작 때 한 번 만든다. `-uiTestingQuizSaveFailsOnce`는 퀴즈마다 한 번이 아니라 실행마다 한 번 실패한다. 이 인자를 쓰는 테스트는 퀴즈를 한 번만 연다.
  - **흐름을 닫을 때의 화면 진입 기록:** 학습 완료에서 흐름을 끝내면 SwiftUI는 `fullScreenCover(onDismiss:)`를 부른다. 그대로 두면 `QuizViewController`가 한 번 더 기록돼 0-1 기준과 달라진다. `QuizFlowFeature.State.isFinished`를 두고 끝내는 중에는 기록하지 않는다.
  - **도메인 타입:** `QuizData`, `QuizResult`, `ExperienceGain`에 `Equatable`을 붙였다(State와 delegate 액션에 들어간다).
  - **로그:** `quiz: start`·`quiz: complete`는 Coordinator 대신 각 View의 `onAppear`에서 남긴다. 남는 횟수는 같다(퀴즈마다 한 번, 학습 완료마다 한 번).
  - **닫기 버튼 아이콘:** `imageScale(.large)`를 붙였다. UIKit system 버튼이 SF Symbol을 그리던 크기와 같다.
  - **접근성 트리에서 달라진 것:** 버튼 안의 글자가 따로 `StaticText`로 나오지 않는다(버튼 라벨은 같다). 학습 완료가 떠 있는 동안 아래 퀴즈 화면 요소가 트리에 남는다(보기 버튼은 비활성). UI 테스트 단언은 바꾸지 않았다.
  - **테스트:**
    - 저장 실패 알림은 버튼을 누르면 닫히므로, 재시도를 두 번 보내 한 번만 처리되는지 보던 단언은 뺐다. 복구할 수 없는 실패는 알림에 재시도 버튼이 없는 것(`.saveFailure(isRetryable: false)`)으로 본다.
    - `QuizCoordinatorTests`의 화면 종류 확인은 `QuizFlowFeatureTests`에서 State 확인으로 바꿨다. "계속 학습하기"의 세 갈래(새 퀴즈, 단어 부족, 오류)를 보는 테스트 2개를 더했다.
    - State의 `init`이 `uuid`·`date`·`withRandomNumberGenerator`를 읽으므로, 테스트는 `fixQuizDependencies`(`StudyStatsTestSupport.swift`)로 값을 넣고 State를 만든다. 보기 순서가 실행마다 달라 `TestStore`는 `exhaustivity = .off`로 쓴다.
      - v2.6.0 후속 변경(#74): 이제 전체 검사로 쓰고, `QuizFeatureTests`에서 다음 문제로 넘어가는 액션 하나만 `withExhaustivity(.off)`로 끈다. 퀴즈 흐름·메인·단어 둘러보기 테스트는 고정 난수로 결과 State를 미리 만든다.
    - `AppDIContainerTests`에서 `QuizDIContainer`의 `make*` 호출 4줄을 지웠다. `LiveClientsTests`가 `quizClient.startQuiz`를 본다.
  - **확인:** 전환 전과 후를 같은 조작으로 찍었다(`quizshots.sh`: 퀴즈, 중단 알림, 정답·오답 표시, 학습 완료 2종, 다시 풀기, 저장 실패 알림 × 라이트·다크). 식별자가 있는 요소의 위치와 크기, 알림의 문구·버튼이 같다. 글자는 0.2pt 안에서 어긋난다. `QuizFlowUITests` 4개의 `screen:` 순서가 0-1 기준과 같다.
- **2026-12-15 PR 단위(2·3단계):** 2단계와 3단계도 단계마다 PR 하나로 묶고, 하위 단계(2-1 ~ 2-6, 3-1 ~ 3-5)는 커밋 단위로 한다(사용자 결정). 2단계 브랜치 `refactor/swiftui-flows`는 1단계 브랜치 위에, 3단계 브랜치는 2단계 브랜치 위에 만든다. 앞 단계 PR의 CI가 통과하면 머지를 기다리지 않고 다음 단계를 시작한다. 각 하위 단계에 적힌 브랜치 이름과 "병렬 워크트리로 해도 된다"는 쓰지 않는다.
- **2026-12-15 1-5에서 계획과 달라진 것:**
  - **`CFBundleLocalizations` 추가:** `LaunchScreen.strings`를 지우면 앱 번들에서 `ko.lproj`가 없어지고 `ja.lproj`만 남는다(한국어는 문자열 카탈로그의 원본 언어라 따로 만들어지지 않는다). 번들이 알리는 지원 언어를 전과 같게 두려고 `Info.plist`에 `CFBundleLocalizations`(ko, ja)를 넣었다. 표시 언어는 넣기 전과 후 모두 같았다: 한국어+일본어 → 한국어, 영어+일본어 → 일본어, 영어 → 한국어.
  - **런치 화면 색이 바뀐다:** 전에는 시스템 배경색(라이트 `#FFFFFF`, 다크 `#000000`)이었고, 이제 `backgroundColor`(라이트 `#FCFAF4`, 다크 `#1A1712`)다. 첫 화면 배경과 같은 색이다.
  - **README:** 기술 스택 표에서 IQKeyboardManager 배지를 지웠다.
  - **확인 방법:** 런치 화면은 앱을 디버거 대기 상태(`simctl launch --wait-for-debugger`)로 멈춰 놓고 찍었다. 그냥 실행하면 알림 권한 창이 바로 덮는다. 키보드 화면 3개는 제거 전과 후를 같은 조작으로 찍어 픽셀 차이가 0인 것을 확인했다(iOS 27.2).
- **2026-12-15 1-4에서 계획과 달라진 것:**
  - **시각과 달력은 live 클로저가 읽는다:** `CalendarClient.fetch`·`StudyStatsClient.fetch`는 인자를 받지 않는다. Reducer는 받은 값을 `fetch`로 넘기기만 했고, 화면이 쓰는 시각·달력은 결과(`StudyCalendar`)에 들어 있어서다. live 클로저가 부를 때마다 `Date()`와 `Calendar.current`를 읽는다. `\.calendar` dependency는 쓰지 않는다. live 값이 자동으로 바뀌는 달력(`autoupdatingCurrent`)이라 시간대가 바뀐 것을 알아채는 비교(`old.timeZone != new.timeZone`)가 동작하지 않는다.
  - **UI 테스트 대체 값:** 캘린더·학습 통계 대체 클라이언트는 자기 고정 시각·달력으로 결과를 만든다. `\.date`를 앱 전체에서 바꾸지 않는다.
  - **`PhotoThemeClient.previewPixelSize`:** 클로저가 아니라 값(`Int`)이다. 실행 중에 바뀌지 않는다.
    - v2.6.0 후속 변경(#71): 화면 크기가 루트 화면이 배치된 뒤에 정해져, 쓰는 시점에 `ScreenSize`를 읽는 클로저(`() -> Int`)로 바꿨다. `DefaultThemeImageRepository.targetPixelSize`도 같다.
  - **전달용 `Reduce`는 도우미 하나:** Store를 만드는 4곳에 같은 `Reduce`가 복사돼 있어 `Feature/Common/Reducer+Forwarding.swift`의 `forwarding(_:to:)`로 모았다. 2단계 화면도 이것을 쓰고, Coordinator가 없어지는 3단계에서 지운다.
  - **`prepareDependencies`는 프로세스에서 한 번만 부른다:** 씬이 다시 연결되면 `SceneDelegate`가 컨테이너를 새로 만들지만 클라이언트는 첫 컨테이너의 것을 계속 쓴다(두 번 부르면 런타임 경고가 난다). 코드에 `shortcut:` 주석으로 남겼고, 컨테이너를 앱에서 한 번만 만드는 3-3에서 없앤다. 그 사이 씬이 다시 연결되면 첫 컨테이너와 새 컨테이너의 Core Data 스택이 함께 살아 있다. 1단계 클라이언트 3개는 통계를 읽거나 테마 이미지를 저장할 뿐이라 UIKit 화면과 `viewContext` 상태를 나누지 않는다. `viewContext`로 쓰는 클라이언트를 처음 더하는 2-1에서, 그 전에 컨테이너를 프로세스에서 한 번만 만들도록 먼저 고친다.
  - **통계 읽기 context:** 캘린더·학습 통계 클라이언트는 앱이 시작할 때 읽기용 background context를 하나씩 만들어 계속 쓴다. 전에는 화면을 열 때마다 만들었다. 읽을 때마다 context를 비우므로 결과는 같다.
  - **`LiveClientsTests`의 컨테이너:** 인메모리 Core Data·가짜 네트워크를 가진 테스트 컨테이너를 따로 만들지 않고, 기존 `AppDIContainerTests`처럼 `AppDIContainer`를 그대로 쓴다. 저장소를 열지 않으므로 조회 결과는 보지 않고 unimplemented 이슈가 없는지만 본다. 설치를 뺐을 때 클라이언트 3개 모두에서 실패하는 것을 확인했다. 실제 Repository와 Core Data 스택까지 내려가므로 `.tags(.integration)`을 붙여 Integration 플랜에서 돈다. 네트워크를 부르는 클라이언트를 더하는 단계는 네트워크를 부르지 않는 엔드포인트를 고르거나 그때 가짜를 넣는다.
  - **`AppDIContainerTests`:** `make*Feature` 호출 4줄을 지웠다. 그 함수들이 없어졌고, 같은 배선은 `LiveClientsTests`가 본다.
  - **Preview:** `#Preview` 안에서는 `@DependencyClient`가 만든 init이 보이지 않아(빌드 오류) 엔드포인트를 하나씩 넣는다(`$0.calendarClient.fetch = …`).
  - **테스트 추가:** 사진 선택기가 첫 등장에서 한 번만 열리는 것을 `PhotoThemeFeatureTests.firstAppearanceOpensPickerOnce`로 확인한다.
- **2026-12-15 1-3에서 계획과 달라진 것:**
  - **`PrimaryFillButton` 비활성 색:** `configurationUpdateHandler`의 `gray30`·`gray45`가 아니라 시스템 색(`tertiarySystemFill`, `tertiaryLabel`)을 쓴다. UIKit filled 버튼은 비활성일 때 시스템이 색을 바꿔 그려서, 화면에 보이던 색은 시스템 색이었다(다크 배경 `#312E2C`). SwiftUI·UIKit 버튼을 나란히 띄워 라이트·다크의 배경색과 글자색이 같은 것을 확인했다.
    - v2.6.0 후속 변경(#69): 같은 색을 UIKit 시스템 색 대신 SwiftUI의 `.fill.tertiary`(배경), `Color.primary.tertiary`(글자)로 그린다. 색 값은 같다.
  - **`SpriteSheetView` 추가:** 시트에서 칸을 잘라 재생하는 부분을 `PetSpriteView`·`WeatherSpriteView`가 함께 쓴다. 칸은 틱마다가 아니라 `body`에서 한 번만 자른다.
  - **스프라이트 타입 파일 분리:** `PetSpriteSheet`·`PetSpriteClip`·`WeatherSpriteSheet`를 UIKit 뷰 파일에서 떼어 각자 파일로 옮겼다. SwiftUI 뷰도 쓰는 타입이라 3-4에서 UIKit 뷰 파일만 지우면 된다.
  - **높이:** `PrimaryFillButton`·`RoundedTextField`는 최소 높이 48을 가진다. 지금 쓰는 곳이 모두 48이다.
  - **테두리 모디파이어:** `View+RoundedBorder.swift`의 `roundedBorder(_:width:radius:)`다.
  - **테스트:** `FlowLayout`의 줄바꿈 계산을 `FlowLayoutTests` 2개로 확인한다.
  - **확인 방법:** `#Preview` 스크린샷 대신, SwiftUI·UIKit 컴포넌트를 나란히 놓은 임시 화면을 시뮬레이터에 띄워 라이트·다크로 비교했다. 임시 화면은 커밋하지 않았다.
- **2026-12-15 1-2에서 계획과 달라진 것:**
  - **컬러셋 10개:** 다크 표면색은 컬러셋을 따로 만들지 않았다. `card`·`surface` 컬러셋의 다크 값으로 들어가고, 따로 읽는 코드가 없다.
  - **`AppFont.Style`:** `scaled(_:relativeTo:)`는 `Font`가 아니라 굵기·크기를 가진 `AppFont.Style`을 받는다(`AppFont.scaled(.footnote, relativeTo: .footnote)`). `Font`에서는 글꼴 이름과 크기를 꺼낼 수 없어서다. 이름 없는 크기는 `scaled(_:size:relativeTo:)`를 쓴다.
  - **`BookTopic.color`:** UIKit용은 `BookTopic+UIColor.swift`의 `uiColor`로 옮기고, SwiftUI용 `color`를 `BookTopic+Color.swift`에 새로 두었다. 학습 통계 도넛 차트가 쓴다. `PetCareStat`의 SwiftUI용 색은 쓰는 화면이 생기는 2-2에서 더한다.
  - **`AppColor`가 컬러셋을 읽는 방법:** 이름 문자열 대신 Xcode가 만들어 주는 `ColorResource`를 쓴다. 컬러셋이 없으면 빌드가 실패한다.
- **2026-12-14 0-2 결과로 바꾼 것** (근거는 `docs/records/swiftui-migration.md` "시험 결과"):
  - **(h) → 1-4:** Store마다 `withDependencies`로 live 값을 넣던 것을, 컨테이너를 만든 직후 `prepareDependencies`를 한 번 부르는 것으로 바꿨다. 앱을 호스트로 도는 테스트로 새지 않는 것을 확인했다. spec 설계 "의존성"의 "Store를 만들 때 넣는다"도 이 뜻으로 읽는다. spec 우려사항 5의 "Store를 만드는 곳에서 빠뜨리는 경우"는 없어진다.
  - **(g) → 1-5:** IQKeyboardManager 제거를 3-4에서 1-5로 당겼다.
  - **(f) → 3-3:** 컨테이너는 `AppDelegate.didFinishLaunching`에서 만들고, 화면 모드는 창이 보일 때 적용한다. `Info.plist`의 `UISceneDelegateClassName`을 지워야 `SceneDelegate`가 불리지 않는다.
  - **(a) → 3-2:** 가운데 벌로 옮기는 때를 OS 버전에 따라 나눴다.
  - **(b) → 1-1, 2단계:** 화면 객체 기준 두 줄을 "화면마다 지킬 것"에 더했다. 단언을 바꿀 곳은 없었다.
- **2026-12-14 0-2에서 하지 못한 것:** iOS 17 런타임을 Xcode 27.2가 내려받지 못해 iOS 17에서는 시험하지 못했다. (a)의 iOS 17 경로 확인은 3-2로 넘겼다.
- **2026-12-14 0-1 화면 진입 기록 기준을 모으는 방법:** MobileBuildMCP로 A1~A19를 직접 조작하는 대신, UI 테스트 43개를 하나씩 돌리며 `screen:` 로그를 모았다. 뒤 단계마다 같은 명령으로 다시 모아 비교할 수 있어서다. UI 테스트가 다루지 않는 경로(설정 → 배경 테마 → 내 사진)만 직접 조작했다.
- **2026-12-14 0-1에서 확인한 것:** 설정에서 개인정보처리방침(Safari)을 닫으면 `SettingTabViewController`가 다시 기록된다. spec 설계 "화면 진입 기록"은 시트를 닫을 때 기록하지 않는다고만 적었다. 2-5에서 Safari를 닫을 때 다시 기록하게 맞춘다. 학습 완료 뒤 `QuizViewController`가 두 번 기록되는 것도 2-1에서 같은 순서로 맞춘다(`docs/records/swiftui-migration.md` "화면 진입 기록 기준").
- **2026-12-14 PR 단위:** 0단계와 1단계는 단계마다 PR 하나로 묶고, 하위 단계는 커밋 단위로 줄였다. 하위 단계마다 PR을 만들면 PR이 7개라 머지를 기다리는 횟수가 많아서다(사용자 결정). 2단계와 3단계는 그대로다.
