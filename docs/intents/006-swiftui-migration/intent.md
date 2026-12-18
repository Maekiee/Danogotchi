# Intent: UIKit 코드를 SwiftUI로 옮기기
Author: Maekiee / Status: approved / Created: 2026-12-14

## 문제 (Problem)

앱 화면 대부분이 UIKit과 RxSwift로 쓰여 있고, 일부만 SwiftUI와 TCA로 쓰여 있다. 2026-12-14 `develop/v2.6.0` 기준 수치는 아래와 같다.

- UIKit 화면 12개, SwiftUI+TCA 기능 3개(캘린더, 학습 통계, 내 사진 테마)
- 화면 전환과 앱 시작도 UIKit이다: Coordinator 6개, `UINavigationController`, `AppDelegate`·`SceneDelegate`
- `import UIKit` 파일 67개(7,275줄), RxSwift를 import하는 앱 파일 30개(5,117줄)

이 상태에서 겪는 문제와 바라는 점은 네 가지다.

- 화면마다 짜는 방식이 달라서, 고치는 방법과 테스트하는 방법도 화면마다 다르다. 한 가지 방식으로 통일하고 싶다.
- UIKit 화면 때문에만 쓰는 패키지(RxSwift·RxCocoa, SnapKit, Toast, IQKeyboardManager)를 없애고 싶다.
- Swift 6(strict concurrency)을 도입하기 전에, 곧 지울 UIKit·RxSwift 코드를 먼저 정리하고 싶다.
- 옮긴 과정과 전후 차이를 자료로 남겨 비교하고 싶다.

## 원하는 결과 (Proposed outcome)

- 앱의 모든 화면이 SwiftUI로 그려지고, 화면 상태와 로직은 이미 쓰고 있는 TCA 방식 하나로 쓰인다.
- 화면 전환과 앱 시작도 SwiftUI 방식으로 바뀐다. Coordinator, `UINavigationController`, `SceneDelegate`는 남지 않는다.
- RxSwift·RxCocoa, SnapKit, Toast, IQKeyboardManager가 프로젝트에서 빠진다.
- 색, 글꼴 같은 디자인 토큰을 SwiftUI에서 바로 쓸 수 있다.
- 사용자가 쓰는 기능의 동작은 지금과 같다. 모습은 SwiftUI 기본 컴포넌트에 맞춰 조금 달라져도 된다.
- 이 작업이 끝나면 Swift 6 도입을 따로 시작할 수 있다.
- 옮기기 전과 후를 비교할 수 있는 기록이 남는다.

## 영향받는 사용자와 시스템 (Affected users and systems)

앱 사용자는 동작이 같은 앱을 쓰되, 화면 모습은 조금 달라질 수 있다. 코드를 고치고 테스트하는 개발자와 Claude, CI도 영향을 받는다.

### UIKit 화면 12개

| 흐름 | 화면 | 띄우는 곳 |
|---|---|---|
| 온보딩 | 관심 주제(`OnboardingInterest`), 배경 테마 검색(`SearchTheme`), 알 선택(`EggSelection`), 펫 이름(`OnboardingPetName`) | `OnboardingCoordinator` |
| 메인 | 단어 둘러보기(`ExploreVocab`, 첫 화면), 펫(`Pet`) | `MainCoordinator` |
| 단어장 | 단어장 목록(`Library`), 단어장 상세(`VocabBookDetail`), 단어 추가·수정(`AddVocab`) | `LibraryCoordinator` |
| 학습 | 퀴즈(`Quiz`), 학습 완료(`CompleteQuiz`) | `QuizCoordinator` |
| 설정 | 설정(`SettingTab`) | `SettingCoordinator` |

- 배경 테마 검색은 온보딩과 설정이 함께 쓴다.
- 설정 흐름은 메일 작성(`MFMailComposeViewController`)과 개인정보처리방침(`SFSafariViewController`)도 띄운다.

### 이미 SwiftUI+TCA인 기능

캘린더, 학습 통계, 내 사진 테마다. Coordinator가 `UIHostingController`로 감싸 UIKit 내비게이션 안에 넣고 있으므로, 화면 전환을 바꾸면 이 화면들을 띄우는 방식도 바뀐다.

### 화면 전환과 앱 진입점

- **Coordinator:** 6개(AppFlow, Main, Onboarding, Library, Quiz, Setting)와 공용 프로토콜 `Feature/Common/Coordinator.swift`가 있다.
- **화면 구성:** 탭 바는 없다. 첫 화면(단어 둘러보기) 위에 단어장, 설정, 캘린더, 학습, 펫이 전체 화면 모달로 뜬다.
- **`AppDelegate`:** Firebase, 푸시 알림 권한, FCM 토큰, IQKeyboardManager를 설정한다.
- **`SceneDelegate`와 `Info.plist`의 scene 설정:** `SceneDelegate`는 창을 만들고 UI 테스트용 시드를 넣는다.
- **`AppFlowCoordinator`:** 데이터 준비에 실패하면 재시도 알림을 띄우고, 온보딩이 끝나면 메인으로 바꾼다.
- **`WindowAppearanceApplier`:** 라이트·다크 모드를 `UIWindow`에 적용한다.
- **LaunchScreen:**
  - `App/Base.lproj/LaunchScreen.storyboard`는 Xcode 템플릿 그대로다. 시스템 배경색만 있는 빈 화면이다.
  - `ko.lproj`·`ja.lproj`의 `LaunchScreen.strings`는 비어 있다.
  - 빌드 설정 `INFOPLIST_KEY_UILaunchStoryboardName = LaunchScreen`이 이 storyboard를 가리킨다.

### 공용 코드

- **`Feature/Common`:**
  - `BaseViewController`: 화면 진입 기록(Crashlytics 로그, Amplitude `screen_viewed`)과 토스트를 맡는다.
  - 그 밖에 `AlertPresenter`, `BaseViewModel`, `Observable+AsyncStream`, `UICollectionView`·`UIView` 확장이 있다.
- **`DesignSystem/Components`:** UIKit 컴포넌트 6개다. `PrimaryFillButton`, `RoundedTextField`, `CircularIconButton`, `CustomProgressView`, `PetSpriteView`, `WeatherSpriteView`이고, SwiftUI 대응물은 없다.
- **`DesignSystem/Tokens`:** `UIColor`·`UIFont`·`CGFloat`로만 되어 있다.
  - SwiftUI 화면은 `Color(AppColor.x)`처럼 감싸서 쓴다.
  - 글꼴 변환 도우미는 캘린더와 학습 통계에 따로 하나씩 있다.
- **남기는 것:**
  - 이미지 처리 코드: `Util/ImageDecoder`, `Util/RemoteImageLoader`, `Data/Device/ThemeImageRenderer`
    - v2.6.0 후속 변경(#63, #72): 세 파일 모두 UIKit 없이 ImageIO·CoreGraphics로 바꿔 남지 않는다.
  - 시스템 화면: 메일 작성, Safari

### 테스트

- **단위 테스트:**
  - RxSwift를 import하는 테스트 파일이 14개 있다. 모두 ViewModel을 relay로 구동한다.
  - UIKit 타입을 직접 확인하는 테스트도 있다: `QuizCoordinatorTests`, `PhotoThemeCoordinatorTests`, `AppFlowCoordinatorTests`, `WaterfallLayoutTests`, `PetSpriteTests`·`WeatherSpriteTests`의 일부
- **UI 테스트:** `DanogotchiUITests`의 테스트 파일 11개가 있다.
  - 많은 쿼리가 UIKit 요소 종류(`collectionViews`, `cells`, `switches`, `segmentedControls`, `sheets`)나 위치(내비게이션 바의 첫 버튼)에 기댄다.
  - 단어 카드 블러를 픽셀로 비교하는 테스트도 있다.

### 패키지와 설정

- 빠지는 패키지: RxSwift 6.10.2(RxSwift·RxCocoa), SnapKit 5.7.1, Toast-Swift 5.1.1, IQKeyboardManager 8.0.3
- 남는 패키지: TCA 1.26.2, Firebase, Amplitude
- `.swiftlint.yml`: RxSwift 위치 규칙, `UIHostingController` 서브클래스 금지 규칙, UIKit 관련 opt-in 규칙을 고쳐야 한다.

## 제약 (Constraints)

- 작업 브랜치는 `develop/v2.6.0`에서 만들어 `develop/v2.6.0`으로 PR을 보낸다.
- 최소 지원은 iOS 17.0이고, 로컬과 CI는 Xcode 27.2를 쓴다. iPhone 전용, 세로 고정이다.
- 사용자가 쓰는 기능의 동작은 바꾸지 않는다. 모습은 바뀌어도 된다.
- SwiftUI로 바꾼 화면과 로직은 지금(캘린더, 학습 통계, 내 사진 테마)과 같이 TCA 방식으로 작성한다.
- 로컬 데이터(Core Data 모델)는 바꾸지 않는다.
- 의존 방향 규칙은 그대로 지킨다. Domain·Core·Util은 화면 프레임워크를 모른다.
- Swift 6 도입은 이 작업이 끝난 뒤 따로 한다.
- CLAUDE.md는 UI 테스트 파일 수정을 막고 있다. 이 작업에서 어떻게 할지는 열린 질문으로 정한다.
- 화면 문구를 추가하거나 바꾸면 `Localizable.xcstrings`에 일본어 번역도 넣는다.

## 열린 질문 (Open questions)

- **UI 테스트:** SwiftUI에 맞는 UI 테스트 방식을 먼저 탐색한 뒤 정한다.
  - 이 작업에서 UI 테스트 파일 수정을 예외로 허용할 것인가?
  - 허용한다면 무엇을 기준으로 바꿀 것인가? 예: 접근성 식별자로만 찾기
- **작업 단위와 순서:** 흐름별로 나눠 병렬 워크트리로 작업할 것인가? 나눈다면 단위와 합치는 순서는 어떻게 할 것인가?
- **중간 상태:** 화면 전환을 언제 바꿀 것인가? 흐름마다 화면과 함께 바꿀 것인가, 화면을 모두 옮긴 뒤 한꺼번에 바꿀 것인가? 그동안 UIKit 내비게이션과 SwiftUI 화면이 섞인 상태를 얼마나 둘 것인가?
- **출시:** v2.6.0에 한 번에 낼 것인가, 나눠서 낼 것인가?
- **옮기기 어려운 동작:** iOS 17 SwiftUI로 그대로 옮기기 어려운 동작을 어떻게 할 것인가?
  - 단어 카드의 무한 반복 세로 페이징(단어 둘러보기)
  - 배경 테마 검색의 2열 워터폴 배치와 무한 스크롤
  - 관심 주제 칩의 줄바꿈 배치
  - 펫·날씨 스프라이트 애니메이션(프레임 전환, 픽셀아트 선명도)
  - 단어 카드의 투명 블러(비공개 레이어를 조작하는 방식)
  - 단어장 목록에서 스크롤하면 나타나는 제목
  - IQKeyboardManager를 뺀 뒤의 키보드 처리
- **모달을 닫은 뒤 갱신:** 지금은 모달을 닫으면 첫 화면이 다시 나타날 때(`viewWillAppear`) 목록을 새로 읽는다. SwiftUI 전체 화면 모달에서는 이 신호가 오지 않는데, 무엇으로 대신할 것인가?
- **화면 진입 기록:** Crashlytics 로그와 Amplitude `screen_viewed`의 화면 이름은 지금 ViewController 타입 이름이다(예: `PetViewController`). 기존 이름을 유지할 것인가, 새 이름으로 바꿀 것인가?
- **디자인 토큰:**
  - SwiftUI용 토큰을 만든 뒤 `UIColor`·`UIFont` 토큰을 남길 것인가? 이미지 처리, 메일, Safari처럼 남는 UIKit 코드가 쓰는지에 따라 정한다.
  - 글꼴 크기가 시스템 설정(Dynamic Type)을 따르는지가 화면마다 다르다. 캘린더·학습 통계는 따르고, 내 사진 테마·단어 카드는 따르지 않는다. 통일할 것인가?
    - v2.6.0 후속 변경(#76): 모든 화면이 따르는 것으로 정했다.
- **기존 문제:** 옮기다가 발견한 기존 문제를 이번에 고칠 것인가?
  - 예: 단어 카드 배경색이 `String.hashValue`로 정해져 앱을 실행할 때마다 바뀐다(`AppColor.swift:51`).
  - 예: 실행되지 않는 코드(`myBookDetailDidTapBack`, `presentationControllerDidDismiss` 등)가 있다.
- **비교 자료:** 전후 비교 자료로 무엇을 남길 것인가? 예: 코드 줄 수, 패키지 수, 빌드 시간, 앱 크기, 테스트 수와 방식

## (추가) 결정

- 2026-12-14 사용자 결정: LaunchScreen은 storyboard와 빈 `.strings`를 지우고 `Info.plist`의 `UILaunchScreen`으로 바꾼다.
  - 조건: 나중에 앱 안 SwiftUI 스플래시 화면으로 쉽게 바꿀 수 있어야 한다. 쉽게 바꿀 수 없으면 처음부터 스플래시 화면을 둔다.
  - 판단: 스플래시 방식도 `UILaunchScreen` 설정은 그대로 쓰고 앱 안 화면만 더한다. 루트 화면이 앱 시작 단계(데이터 준비 → 온보딩·메인)를 상태로 가지면, 스플래시 화면 하나를 끼우는 것으로 끝난다. 그래서 `UILaunchScreen`으로 진행하고, 루트 화면을 이렇게 만드는 것을 spec의 요구사항에 넣는다.
  - spec에서 정할 것: 런치 화면 배경색(시스템 배경 또는 `backgroundColor` 에셋). 나중에 스플래시로 넘어갈 때 화면이 끊기지 않으려면 두 화면의 배경색이 같아야 한다.
  - spec을 쓸 때 "storyboard 유지"와 "지금 바로 스플래시 화면 추가"는 "기각한 대안"으로 옮긴다.
