# Spec: UIKit 코드를 SwiftUI로 옮기기
Source: ./intent.md
Status: approved

## 목표 (Objective)

코드를 고치고 테스트하는 개발자와 Claude를 위한 작업이다. 앱의 UIKit·RxSwift 코드를 SwiftUI·TCA로 옮겨, 화면·화면 전환·앱 시작을 한 가지 방식으로 쓴다. Swift 6 도입 전에 지울 코드를 정리하고, 전후 차이를 기록으로 남긴다.

성공하면 아래 상태가 된다.

- 모든 화면이 SwiftUI로 그려지고, 화면 상태와 로직은 TCA Reducer에 있다.
- 화면 전환은 TCA 내비게이션(`NavigationStack`, `@Presents`)이 맡는다. Coordinator, `UINavigationController`, `UIHostingController`, `SceneDelegate`, LaunchScreen storyboard는 없다.
- RxSwift·RxCocoa, SnapKit, Toast, IQKeyboardManager가 프로젝트에 없다.
- `import UIKit`은 허용 목록에 적은 파일에만 남는다(설계 "남는 UIKit").
- 사용자가 쓰는 기능의 동작은 지금과 같다. 화면 진입 기록의 이름과 시점도 같다.
- 전후 비교 자료가 `docs/records/swiftui-migration.md`에 남는다.

## 사용자 시나리오와 인수 조건 (User stories & acceptance criteria)

- 앱 사용자는 지금과 같은 순서로 온보딩을 마치고 메인 화면에 들어간다.
  - 인수 조건:

    |  | Given | When | Then |
    |---|---|---|---|
    | A1 | 처음 설치 | 앱을 실행한다 | 관심 주제 → 배경 테마 → 알 선택 → 펫 이름 순서로 진행되고, 끝나면 단어 둘러보기로 바뀐다 (`OnboardingFlowUITests`) |
    | A2 | 테마까지 고르고 앱을 껐다 | 다시 실행한다 | 알 선택부터 시작한다 |
    | A3 | 온보딩 중 배경 테마 화면 | "내 사진으로 지정"을 누른다 | 전체 화면으로 내 사진 테마가 뜨고 사진 선택기가 한 번만 자동으로 열린다 (`PhotoThemeOnboardingUITests`) |
    | A4 | 온보딩을 마친 사용자 | 앱을 실행한다 | 단어 둘러보기가 첫 화면이다 |
    | A5 | 앱 시작 데이터 준비가 실패한다 | 앱을 실행한다 | "데이터 준비 실패" 알림이 뜨고, "재시도"를 누르면 다시 준비한다 |

- 앱 사용자는 메인 화면에서 각 기능을 열고 닫는다.
  - 인수 조건:

    |  | Given | When | Then |
    |---|---|---|---|
    | A6 | 단어 둘러보기 | 단어장·설정·캘린더·학습·펫 버튼을 누른다 | 각 화면이 전체 화면으로 뜨고, 닫으면 단어 둘러보기로 돌아온다 (`ExploreNavigationUITests`) |
    | A7 | 단어장에서 학습할 단어장을 바꿨다 | 단어장을 닫는다 | 단어 둘러보기의 카드가 바뀐 단어장 기준으로 다시 읽힌다 (`VocabBookFlowUITests`) |
    | A8 | 단어 카드가 2개 이상 | 카드를 위아래로 넘긴다 | 한 장씩 넘어가고, 끝에서 처음으로 끊김 없이 이어진다 |

- 앱 사용자는 단어장, 학습, 펫, 설정, 캘린더·학습 통계를 지금처럼 쓴다.
  - 인수 조건:

    |  | Given | When | Then |
    |---|---|---|---|
    | A9 | 내 단어장 | 단어를 추가·수정·삭제한다 | 추가하면 입력이 비워지고 "단어가 추가 되었습니다." 토스트가 뜬다. 수정하면 상세로 돌아와 "단어가 수정 되었습니다." 토스트가 뜬다. 삭제는 액션 시트로 한다 (`VocabBookEditUITests`) |
    | A10 | 퀴즈 중 | 보기를 고른다 | 정답·오답 색이 보이고 1초 뒤 다음 문제로 넘어간다. 닫기를 누르면 "학습 중단" 확인 알림이 뜬다. 저장에 실패하면 "저장 실패" 알림에서 재시도할 수 있다 (`QuizFlowUITests`) |
    | A11 | 학습 완료 화면 | 계속 학습하기·틀린 문제 다시 풀기·학습 끝내기를 누른다 | 지금과 같은 화면으로 이어진다 |
    | A12 | 펫 화면 | 돌보기·레벨업·부활을 누른다 | 상태·토스트·확인 알림이 지금과 같다. 날씨에 맞는 배경과 펫 애니메이션이 움직인다 (`PetUITests`) |
    | A13 | 설정 | 알림 스위치, 화면 모드, 문의하기, 개인정보처리방침, 배경 테마 변경을 쓴다 | 동작과 저장 결과가 지금과 같다 (`SettingUITests`) |
    | A14 | 캘린더 | 날짜·단어·학습 통계를 연다 | 지금처럼 push되고, 단어 상세는 중간·큰 높이 시트로 뜬다 (`CalendarUITests`, `StudyStatsUITests`) |

- 앱 사용자는 앱 안에서 고른 화면 모드를 앱 전체에서 본다.
  - 인수 조건:

    |  | Given | When | Then |
    |---|---|---|---|
    | A15 | 시스템은 라이트, 앱은 다크로 설정 | 앱을 다시 실행한다 | 첫 화면부터 다크로 그려진다. 메일 작성·Safari·알림도 다크다 |
    | A16 | 앱 안에서 화면 모드를 "시스템"으로 되돌린다 | 설정을 닫는다 | 앱 전체가 시스템 모드를 따른다 |

- 앱 사용자는 실행할 때 런치 화면을 본다.
  - 인수 조건:

    |  | Given | When | Then |
    |---|---|---|---|
    | A17 | 새로 설치 | 앱을 실행한다 | 런치 화면은 `backgroundColor` 에셋 색(라이트 #FCFAF4, 다크 #1A1712)만 있는 빈 화면이다. 앱 번들에 storyboard가 없다 |

- 서비스 운영자는 화면 진입 기록을 지금처럼 본다.
  - 인수 조건:

    |  | Given | When | Then |
    |---|---|---|---|
    | A18 | 옮긴 화면 12개 | 화면이 나타난다 | Crashlytics 로그와 Amplitude `screen_viewed`의 화면 이름이 지금과 같다. 예: `PetViewController` |
    | A19 | 단어 둘러보기 위에 전체 화면으로 뜬 기능 | 그 기능을 닫는다 | 지금처럼 단어 둘러보기의 화면 진입이 다시 기록된다 |

- 개발자와 Claude는 테스트를 지금처럼 돌리고 고친다.
  - 인수 조건:

    |  | Given | When | Then |
    |---|---|---|---|
    | A20 | 마이그레이션 뒤 | `test -testPlan Unit`, `test -testPlan Integration`을 실행한다 | 모두 통과한다. RxSwift ViewModel 테스트 92개(14개 파일)가 확인하던 시나리오마다 대응하는 `TestStore` 테스트가 있다 |
    | A21 | 마이그레이션 뒤 | UI 테스트 전체를 실행한다 | 43개가 모두 통과한다. 테스트 이름과 단언(확인하는 내용)은 마이그레이션 전과 같다 |
    | A22 | 다음에 화면 구조가 바뀐다 | UI 테스트를 고친다 | 요소를 찾는 코드는 `DanogotchiUITests/Screens/`의 화면 객체에만 있어서 그 파일만 고친다 |
    | A23 | 새 화면 파일에 `import UIKit`을 쓴다 | 린트를 돌린다 | 허용 목록 밖이면 SwiftLint 오류가 난다 |

## 요구사항 (Requirements)

- **화면:** UIKit 화면 12개를 SwiftUI View와 TCA Reducer로 옮긴다. 기존 ViewModel, ViewController, 셀, `BaseViewController`, `BaseViewModel`은 지운다.
- **화면 전환:** Coordinator 6개, 공용 `Coordinator` 프로토콜, `UINavigationController`, `UIHostingController`를 지우고 TCA 내비게이션으로 바꾼다.
- **이미 SwiftUI인 기능:** 캘린더, 학습 통계, 내 사진 테마를 같은 내비게이션 트리에 넣는다.
  - init으로 받던 클로저(`fetch`, `onClose`, `onNavigate`, `onThemeSaved`)를 dependency와 delegate 액션으로 바꾼다.
  - 화면 동작과 알림 방식은 바꾸지 않는다.
- **앱 진입점:**
  - `@main`을 SwiftUI `App`으로 옮기고, `AppDelegate`는 `@UIApplicationDelegateAdaptor`로 남긴다(Firebase, 푸시, FCM).
  - `SceneDelegate`와 `Info.plist`의 scene 설정은 지운다.
- **루트 화면:** 앱 시작 단계를 상태로 가진다(데이터 준비 중, 준비 실패, 온보딩, 메인). 나중에 앱 안 스플래시 화면을 이 상태에 하나 더해 넣을 수 있게 한다(intent의 LaunchScreen 결정 조건).
- **LaunchScreen:**
  - `LaunchScreen.storyboard`와 `ko.lproj`·`ja.lproj`의 `LaunchScreen.strings`를 지운다.
  - 빌드 설정 `INFOPLIST_KEY_UILaunchStoryboardName`을 지운다.
  - `Info.plist`에 `UILaunchScreen`(`UIColorName` = `backgroundColor`)을 둔다.
- **패키지:** RxSwift(RxSwift·RxCocoa), SnapKit, Toast-Swift, IQKeyboardManager를 프로젝트와 `Package.resolved`에서 뺀다.
- **디자인 토큰:**
  - `AppColor`·`AppFont`를 SwiftUI `Color`·`Font` 토큰으로 바꾸고 `UIColor`·`UIFont` 토큰은 지운다.
  - 글꼴 토큰은 고정 크기와 Dynamic Type을 따르는 크기를 둘 다 제공한다. 각 화면은 지금 동작을 유지한다(캘린더·학습 통계만 따름).
    - v2.6.0 후속 변경(#76): 고정 크기 토큰을 지우고 모든 화면이 글자 크기 설정을 따른다.
- **공용 컴포넌트:** `DesignSystem/Components`의 UIKit 컴포넌트 6개를 SwiftUI로 옮긴다. 토스트, 빈 상태 문구, 테두리처럼 여러 화면이 쓰던 UIKit 도우미도 SwiftUI로 옮긴다.
- **화면 진입 기록:**
  - 이름은 지금 이름(ViewController 타입 이름)을 문자열로 그대로 쓴다.
  - 기록하는 시점도 지금과 같다.
  - 로컬에서 확인할 수 있게 DEBUG 전용 로그를 더한다(설계 "화면 진입 기록").
- **UI 테스트:**
  - 이 작업에 한해 UI 테스트 파일을 고친다.
  - 요소를 찾는 코드는 화면 객체로 옮긴다.
  - 테스트 이름, 시나리오, 단언은 바꾸지 않는다.
- **단위 테스트:**
  - RxSwift ViewModel 테스트는 같은 시나리오의 `TestStore` 테스트로 바꾼다.
  - UIKit 타입을 확인하던 Coordinator·레이아웃·스프라이트 테스트는 같은 규칙을 확인하는 Reducer·순수 함수 테스트로 바꾼다.
- **린트:**
  - `.swiftlint.yml`에서 RxSwift 위치 규칙, `UIHostingController` 서브클래스 금지 규칙, UIKit 전용 opt-in 규칙을 지운다.
  - Feature·DesignSystem에서 허용 목록 밖의 `import UIKit`을 막는 규칙을 더한다.
- **문서:**
  - 전후 비교 자료 `docs/records/swiftui-migration.md`를 쓴다.
  - `docs/rules/test-types.md`에 화면 객체 규칙을 한 줄 더한다.
- **죽은 코드:** 실행되지 않는 코드는 옮기지 않는다. 예: `myBookDetailDidTapBack`, `presentationControllerDidDismiss`, 아무도 보내지 않는 `ActionType.dismiss`, 화면에 붙지 않은 라벨.

## 설계 (Design)

### 최종 구조

```
DanogotchiApp (@main App, @UIApplicationDelegateAdaptor(AppDelegate))
└ AppFeature / AppView          단계: preparing → failed(재시도 알림) | onboarding | main
  ├ OnboardingFlowFeature       NavigationStack: interest(또는 eggSelection) → searchTheme → eggSelection → petName
  │  └ fullScreenCover: PhotoTheme (NavigationStack, 제목 "내 사진으로 지정", 닫기 버튼)
  └ MainFeature                 루트: ExploreVocabFeature
     └ destination (fullScreenCover)
        ├ library   LibraryFlowFeature     NavigationStack: library → bookDetail → addVocab
        ├ setting   SettingFlowFeature     NavigationStack: setting → searchTheme → photoTheme, sheet: 메일·Safari
        ├ calendar  StudyStatsFlowFeature  NavigationStack: calendar → stats → words, sheet: 단어 상세
        ├ quiz      QuizFlowFeature        quiz, fullScreenCover: completeQuiz
        └ pet       PetFeature             NavigationStack(제목 바와 닫기 버튼용)
```

- **이름 규칙:** `NavigationStack`이나 모달을 가진 상위 기능은 `*FlowFeature`로, 화면 하나는 `*Feature`로 짓는다.
- **위치:**
  - `AppFeature`, `AppView`, `DanogotchiApp`은 `App/Root/`에 둔다.
  - 나머지는 지금 폴더 구조(`Feature/<이름>/Reducer`, `View`, `Components`)를 따른다.
- **TCA 사용 방식:** 지금 TCA 화면과 같다(`@Reducer`, `@ObservableState`, `BindableAction`). 내비게이션에는 다음을 쓴다.
  - push: `StackState`와 `@Reducer enum Path`
  - 모달: `@Presents`와 `@Reducer enum Destination`
  - View: SwiftUI 기본 모디파이어에 `$store.scope(...)`를 넘긴다
- **하위 → 상위 전달:** 하위 기능은 `Action.delegate(...)`로 상위에 알린다. 상위는 그 액션을 받아 `path`나 `destination`을 바꾼다.
  - 예: 단어 수정 완료 → pop하고 토스트
  - 예: 학습 끝내기 → 퀴즈 닫기

### 의존성

- **이유:** `@Reducer enum`(Path·Destination)은 하위 Reducer를 `Type()`으로 만든다(TCA 1.26.2 `ReducerMacro.swift:537`). case에 기본값 식은 줄 수 있지만 실행 중에 만든 값은 넘길 수 없다. 그래서 init으로 클로저를 넣는 지금 방식은 내비게이션 트리 안에서 쓸 수 없다.
- **클라이언트:** 화면마다 `@DependencyClient struct <이름>Client`를 둔다. 지금 init 클로저(`fetch`, `reportError` 등)를 같은 모양의 클로저 프로퍼티로 옮긴 것이다.
  - 파일: `Feature/<이름>/Reducer/<이름>Client.swift`
  - `TestDependencyKey`의 `testValue`는 매크로가 만드는 unimplemented 값이다.
- **live 값:**
  - Feature는 Data 구현 타입을 모르므로(린트 규칙) live 값은 App 레이어 `App/DI/`에서 지금 `*DIContainer`의 `make*` 함수로 만든다.
  - 앱의 Store를 만들 때 `withDependencies`로 한 번에 넣는다. 이 일은 `AppDIContainer`의 함수 하나가 맡는다.
- **TCA 기본 dependency:** UUID·현재 시각·시간 지연·무작위 섞기는 `@Dependency(\.uuid)`, `\.date`, `\.continuousClock`, `\.withRandomNumberGenerator`로 받는다.
  - 예: 퀴즈의 세션 ID와 시작 시각, 1초 자동 넘김, 보기 섞기
  - 퀴즈의 1초 자동 넘김은 ViewController에서 Reducer로 옮긴다.
- **UI 테스트 대체 구현:** `UITestingSupport`가 만들던 대체 구현은 같은 클라이언트의 대체 값으로 넣는다. 예: 날씨, 학습 통계, 캘린더, 테마 검색, 경험치 저장 실패
- **Preview:**
  - `TestDependencyKey`만 따르면 Preview에서도 unimplemented 값이 쓰인다(`previewValue`의 기본값이 `testValue`다).
  - 그래서 화면 `#Preview`는 Store를 만들 때 `withDependencies`로 보여 줄 값을 넣는다.
  - `.dependencies` preview trait은 iOS 18 이상에서만 동작하므로 쓰지 않는다.

### 화면 전환 세부

- **전체 화면 모달:** 지금 `.fullScreen`으로 띄우던 것은 `fullScreenCover`로 띄운다.
- **시트:** 지금 `.pageSheet`로 띄우던 것은 `sheet`로 띄운다. 단어 상세는 `presentationDetents([.medium, .large])`와 `presentationDragIndicator(.visible)`를 붙인다.
- **알림:** 새로 옮기는 화면은 TCA `AlertState`·`ConfirmationDialogState`를 `@Presents`로 띄운다. 이미 SwiftUI인 3개 기능의 알림 방식은 바꾸지 않는다.
- **단어 둘러보기 갱신:** `MainFeature`가 destination이 닫히는 것을 받아 `ExploreVocabFeature`에 새로고침을 보낸다. 지금 `viewWillAppear`가 하던 일이다. 학습 단어장 변경 스트림(`activeBookChanged`)은 지금처럼 계속 받는다.
- **pop 뒤 갱신:** 단어장 상세는 단어 추가·수정에서 돌아오면 목록을 다시 읽는다. 상위가 delegate 액션을 받아 보낸다.
- **펫 화면 갱신:** 앱이 다시 활성화될 때 새로고침하는 동작은 `scenePhase`가 `.active`가 될 때 액션을 보내는 것으로 바꾼다.
- **내 사진 테마:** 사진 선택기를 자동으로 여는 일은 Coordinator가 하던 것을 `PhotoThemeFeature`의 첫 등장 액션으로 옮긴다. 한 번만 열린다.
- **학습 흐름:**
  - 학습 완료는 퀴즈 위 `fullScreenCover`로 띄운다.
  - "계속 학습하기"는 퀴즈 상태를 새 퀴즈로 바꾼다. 지금처럼 애니메이션 없이 루트를 교체한다.
  - "학습 끝내기"와 "종료"는 퀴즈 흐름 전체를 한 번에 닫는다.

### 옮기기 어려운 동작

| 동작 | 방법 |
|---|---|
| 단어 카드 무한 반복 세로 페이징 | `ScrollView` + `LazyVStack` + `scrollTargetBehavior(.paging)` + `scrollPosition(id:)`, 항목 3벌. 멈춘 위치가 가운데 벌을 벗어나면 애니메이션 없이 가운데로 옮긴다. plan의 첫 단계에서 iOS 17로 시험한다 (우려사항 1) |
| 배경 테마 2열 워터폴 | 열 2개를 `LazyVStack`으로 두고, 항목을 짧은 열에 넣는 배치는 순수 함수로 계산한다. 끝 근처 항목이 나타나면 다음 쪽을 읽는다 |
| 관심 주제 칩 줄바꿈 | `DesignSystem`에 SwiftUI `Layout`(줄바꿈 배치)을 둔다 |
| 펫·날씨 스프라이트 | `TimelineView`로 프레임 번호를 고르고, 시트에서 자른 이미지를 `interpolation(.none)`으로 그린다. 프레임 고르는 규칙은 순수 함수로 둔다 |
| 단어 카드 투명 블러 | 비공개 레이어 조작(`TransparentBlurView`)을 지우고 `Material`을 쓴다. 블러 영역은 라이트 색 구성으로 고정해 라이트·다크에서 같게 보이게 한다 |
| 단어장 목록 스크롤 제목 | 내비게이션 큰 제목(`navigationBarTitleDisplayMode(.large)`)으로 바꾼다. 스크롤하면 작은 제목으로 줄어든다 |
| 키보드 | SwiftUI 기본 키보드 회피를 쓴다. 검색은 `onSubmit`으로 Return에서만 실행한다 |
| 메일 작성, Safari | `UIViewControllerRepresentable`로 감싸 `sheet`로 띄운다 |
| 사진 자르기(`PhotoCropView`) | 지금 `UIViewRepresentable`(확대·이동되는 `UIScrollView`)을 그대로 둔다 |

### 남는 UIKit (허용 목록)

| 파일 | 이유 |
|---|---|
| `App/AppDelegate.swift` | Firebase·푸시·FCM. `UIApplicationDelegate`가 필요하다 |
| `App/DI/WindowAppearanceApplier.swift` (`AppearanceMode`의 `userInterfaceStyle` 포함) | 앱 화면 모드를 창 전체에 적용한다. 메일·Safari·알림까지 따르게 하려면 창에 적용해야 한다 (A15) |
| 메일 작성·Safari 감싸개 (`Feature/Setting/Components/MailComposeView.swift`, `SafariView.swift`) | SwiftUI 대응 API가 없다. `import UIKit` 대신 `MessageUI`·`SafariServices`를 import한다 |
| `Feature/PhotoTheme/View/PhotoCropView.swift` | iOS 17 SwiftUI `ScrollView`는 확대를 지원하지 않는다 |

- `.swiftlint.yml`의 `uikit_in_presentation`은 `PhotoCropView`를 `excluded`로 뺀다. 메일·Safari 감싸개는 `UIKit`을 import하지 않아 예외가 필요 없다. App 파일은 이 규칙의 대상이 아니다.
- v2.6.0 후속 변경: 처음 표에 있던 행 중 아래는 UIKit 없이 바꿔 뺐다.
  - `Util/ImageDecoder.swift`, `Util/RemoteImageLoader.swift`: ImageIO·CoreGraphics로 바꿈(#63)
  - `Data/Device/ThemeImageRenderer.swift`: `CGContext`로 바꿈(#72)
  - `App/UITesting/*.swift`: 시드 이미지를 CoreGraphics·ImageIO로 만듦(#65)
  - `AppearanceMode`의 `userInterfaceStyle`: `AppearanceMode+Style.swift`에서 `WindowAppearanceApplier.swift` 안으로 옮김(#65)

### 화면 진입 기록

- 기록 함수는 지금과 같은 `CrashReporter.screenDidAppear(_:)`다.
- **이름:** 지금 이름 12개를 문자열로 그대로 쓴다.
  - `OnboardingInterestViewController`, `SearchThemeViewController`, `EggSelectionViewController`, `OnboardingPetNameViewController`
  - `ExploreVocabViewController`, `PetViewController`
  - `LibraryViewController`, `VocabBookDetailViewController`, `AddVocabViewController`
  - `QuizViewController`, `CompleteQuizViewController`, `SettingTabViewController`
- **시점:** 지금 `viewDidAppear`가 불리던 때와 같다.
  - 화면이 처음 나타날 때
  - push한 화면에서 돌아올 때
  - 그 화면 위의 전체 화면 모달이 닫힐 때
  - 시트나 알림이 닫힐 때는 기록하지 않는다(지금과 같음).
- **방법:** 처음 나타날 때와 돌아올 때는 View의 `onAppear`에서 남긴다. 전체 화면 모달이 닫힐 때는 띄운 쪽의 `fullScreenCover(onDismiss:)`에서 남긴다.
- **확인 방법:**
  - 지금 `CrashReporter.log`는 Crashlytics에만 보내 로컬에서 볼 수 없다.
  - 그래서 `CrashReporter.screenDidAppear`에 DEBUG 빌드에서만 남는 `AppLogger` 로그(`screen: <이름>`)를 더한다.
  - 마이그레이션 전 코드에도 같은 로그를 먼저 넣고 흐름별 기록 순서를 남겨 두었다가, 후와 비교한다.

### 디자인 토큰과 공용 컴포넌트

- **색:**
  - `AppColor`는 SwiftUI `Color`를 돌려준다.
  - 라이트·다크가 다른 의미 색 7개(`textSecondary`, `card`, `surface`, `groupedBackground`, `outline`, `inverse`, `onInverse`)는 에셋 카탈로그 컬러셋으로 옮긴다.
  - 코드에 적힌 색(`appWhite`, `appGreen`, `appRed`, 다크 표면색)도 컬러셋으로 옮긴다.
  - `pastel(for:)`는 지금 계산식 그대로 `Color(hue:saturation:brightness:)`로 바꾼다. 실행마다 색이 바뀌는 동작도 그대로 둔다(사용자 결정).
- **글꼴:** `AppFont`는 SwiftUI `Font`를 돌려준다.
  - Dynamic Type을 따르는 크기: `Font.custom(_:size:relativeTo:)`
  - v2.6.0 후속 변경(#76): 처음에는 고정 크기(`Font.custom(_:fixedSize:)`)도 두었으나 지웠다. 모든 토큰이 글자 크기 설정을 따른다.
  - 캘린더·학습 통계에 따로 있던 글꼴 변환 도우미 두 개는 이 토큰으로 바꾼다.
- **컴포넌트:** UIKit 컴포넌트 6개는 같은 이름의 SwiftUI View로 옮긴다. 토스트는 `DesignSystem`의 SwiftUI 모디파이어로 둔다(가운데, 0.8초).
  - 표시할 문구는 Reducer state가 가진다.

### UI 테스트

- **화면 객체:** `DanogotchiUITests/Screens/<화면>Screen.swift`에 화면별 요소 찾기를 모은다. 테스트 본문은 화면 객체만 쓴다.
- **찾는 기준:**
  - 기본은 접근성 식별자로 찾는다. 요소 종류에 상관없이 찾는 기존 도우미 `app.element(_:)`를 쓴다.
  - 요소 종류 자체가 확인할 내용이면 종류로 찾는다. 예: 스위치 값 `"1"`/`"0"`, 알림, 액션 시트, 세그먼트 선택 상태
  - 이름이나 위치로 찾던 것에는 식별자를 붙여 바꾼다. 예: 내비게이션 바 첫 버튼, 제목 텍스트로 찾던 버튼
- **식별자와 접근성 값:** 지금 붙어 있는 접근성 식별자·라벨·값은 모두 같은 문자열로 옮긴다.
- **숨김과 없음:** 지금 숨겨서 접근성 트리에 없던 요소는 SwiftUI에서도 그리지 않는다(`if`). 예: 틀린 문제가 없을 때의 "학습 끝내기"
- **먼저 확인할 것:** SwiftUI 요소가 XCUITest에서 어떤 종류로 보이는지 plan의 첫 단계에서 확인하고 `docs/records/swiftui-migration.md`에 표로 남긴다.
  - 예: `List`와 셀, `LazyVStack`, `Toggle`, 세그먼트 `Picker`, 빈 `TextField`의 값, `confirmationDialog`, 내비게이션 뒤로 버튼

### 단위 테스트

- **ViewModel 테스트:** RxSwift ViewModel 테스트 14개 파일(92개)은 화면별 `<이름>FeatureTests`의 `TestStore` 테스트로 바꾼다. 기존 테스트와 새 테스트의 대응표는 plan에 둔다.
- **Coordinator 테스트:** `AppFlowCoordinatorTests` 2개, `QuizCoordinatorTests` 5개, `PhotoThemeCoordinatorTests` 1개는 `AppFeature`·`QuizFlowFeature`·`SettingFlowFeature`의 내비게이션 상태 테스트로 바꾼다. 예: 닫기 → "학습 중단" `AlertState`의 버튼과 역할
- **레이아웃·스프라이트 테스트:**
  - `WaterfallLayoutTests` 5개는 열 배치 함수 테스트로 바꾼다.
  - `PetSpriteTests`·`WeatherSpriteTests` 중 `CALayer`를 확인하던 테스트는 프레임 선택 함수 테스트로 바꾼다.
  - 나머지 스프라이트 시트 해석 테스트는 그대로 둔다.
- **그대로 두는 테스트:** `PhotoCropScrollViewTests` 8개와 이미지 처리 테스트
- **TCA 기본 dependency:** 테스트에서는 `uuid`·`date`·`continuousClock`이 unimplemented 값이다. 이 값을 쓰는 Reducer의 테스트는 값을 넣는다. 예: `.incrementing`, `.constant(...)`, `TestClock()`

### 린트

- **지우는 규칙:**
  - custom rule: RxSwift 위치 규칙, `UIHostingController` 서브클래스 금지 규칙
  - opt-in 규칙 중 Interface Builder에만 해당하는 것: `prohibited_interface_builder`, `private_outlet`, `private_action`
- **유지하는 규칙:**
  - `legacy_uigraphics_function`은 이미지 처리 코드에 남는 의미가 있어 유지한다.
    - v2.6.0 후속 변경(#63, #72): 이미지 처리 코드가 UIKit을 쓰지 않아 지금은 이 규칙에 걸릴 코드가 없다. 규칙은 남아 있다.
  - `weak_delegate`, `overridden_super_call`, `prohibited_super_call`은 남는 `UIScrollView` 서브클래스와 감싸개 코드에 해당해 유지한다.
- **더하는 규칙:** Feature·DesignSystem의 `import UIKit`을 막는 custom rule. 허용 목록에서 `UIKit`을 import하는 파일은 `excluded`로 뺀다.
- **바뀌는 주석:** `closure_parameter_position` 비활성화 이유 주석(DiffableDataSource)은 해당 코드가 없어지므로 규칙을 켤지 plan에서 확인한다.

### 비교 자료

`docs/records/swiftui-migration.md`에 `docs/records/swift-testing-migration.md`와 같은 형식(측정 조건, 전후 표)으로 아래를 남긴다.

| 항목 | 기준 |
|---|---|
| 코드 줄 수, 파일 수 | `Danogotchi/` 레이어별(App, Feature, DesignSystem) |
| `import UIKit`·RxSwift 파일 수 | `grep` |
| 패키지 수 | `Package.resolved`의 직접 의존 패키지 |
| 클린 빌드 시간 | 로컬 `Danogotchi-dev` Debug, 3회 중앙값 |
| 앱 크기 | Release 빌드의 `.app` 크기 |
| 테스트 수와 시간 | Unit·Integration·UI 전체. 시간은 xcresult 기준 |
| 테스트 방식 | 기존 테스트 → 새 테스트 대응표 요약 |
| SwiftUI 요소 종류 대응 | UI 테스트 첫 단계에서 확인한 표 |

### 작업 단위와 중간 상태

- **흐름 단위:** 흐름 하나의 화면과 그 흐름의 Coordinator를 함께 TCA로 바꾼다. 흐름은 온보딩, 단어장, 학습, 설정, 캘린더·학습 통계다.
- **중간 상태:** 아직 UIKit인 상위 Coordinator(`MainCoordinator`, `AppFlowCoordinator`)가 바뀐 흐름의 `*FlowFeature`를 `UIHostingController`로 띄운다.
  - 흐름의 바깥으로 나가는 일(닫기, 온보딩 완료)만 이 기간에 클로저로 상위 Coordinator에 알린다. 지금 TCA 화면과 같은 방식이다.
- **마지막 단계:** 메인(단어 둘러보기, 펫)과 루트, 앱 진입점을 바꾼다. 이때 남은 Coordinator, 클로저, `UIHostingController`를 지운다.
- **PR:** 흐름마다 `develop/v2.6.0`에서 브랜치를 만들어 `develop/v2.6.0`으로 보낸다. PR마다 앱이 빌드되고 모든 테스트가 통과해야 한다.
- **plan에서 정할 것:** 공용 준비 작업(토큰, 컴포넌트, 클라이언트 방식, 화면 객체)의 범위, 흐름의 순서, 병렬 워크트리 여부

### 디자인

- 해당 없음. 새 디자인은 없다. 모습은 SwiftUI 기본 컴포넌트에 맞춰 조금 달라질 수 있다(intent 제약).

## 적용한 제약과 정책 (Constraints applied)

- **동작:** 사용자가 쓰는 기능의 동작은 바꾸지 않는다. 모습은 바뀌어도 된다.
- **접근성:** 지금 붙어 있는 접근성 라벨·값·특성을 SwiftUI에서도 같은 문자열로 둔다. 예: 하트 바, 경험치, 스탯 행, 알 셀의 선택·준비중 특성
- **현지화:** 화면 문구는 지금 `Localizable.xcstrings` 키를 그대로 쓴다. 새 문구가 생기면 일본어 번역도 넣는다.
  - 단어 추가 화면 제목 "Add a word"·"Edit a word"는 지금처럼 번역하지 않는다(UI 테스트가 이 문자열로 찾음).
- **개인정보:** 문의 메일 본문(버전, 기기, OS, 설치 ID)은 지금과 같다.
- **분석:** 화면 진입 기록의 이름과 시점이 같다(A18, A19). 다른 Amplitude 이벤트 보내는 코드는 Domain·UseCase에 있어 바뀌지 않는다.
- **의존 방향:** Domain·Core·Util은 화면 프레임워크와 Reducer를 모른다. Feature는 Data 구현 타입을 모른다. 클라이언트의 live 값은 App 레이어에서 만든다.
- **데이터:** Core Data 모델은 바꾸지 않는다.
- **도구:** 최소 iOS 17.0, Xcode 27.2, `SWIFT_VERSION = 5.0`은 그대로 둔다. Swift 6은 이 작업 뒤에 한다.
  - v2.6.0 후속 변경: 이 작업 뒤 앱·단위 테스트(#61)와 UI 테스트(#70) 타깃을 모두 `SWIFT_VERSION = 6.0`으로 올렸다.
- **파일:** 새 파일에는 최상위 타입을 하나만 둔다. `project.pbxproj`는 LaunchScreen 빌드 설정과 패키지를 빼는 일 말고는 고치지 않는다.

## 경계 (Boundaries)

- ✅ Always:
  - 흐름 단위로 `develop/v2.6.0`에서 브랜치를 만든다.
  - TCA 방식으로 쓴다.
  - 기존 접근성 식별자·라벨·값과 화면 진입 기록 이름을 유지한다.
  - 실행되지 않는 코드는 옮기지 않는다.
  - UI 테스트의 요소 찾기를 화면 객체로 옮긴다(이 작업 한정).
  - 화면을 고치면 MobileBuildMCP로 직접 조작하고 스크린샷으로 확인한다.
- ⚠️ Ask first:
  - UI 테스트의 이름·시나리오·단언을 바꿔야 할 때
  - 단어 카드 무한 페이징이 iOS 17 SwiftUI로 안 될 때 대안을 고를 때
  - 허용 목록 밖에 UIKit을 남겨야 할 때
  - 사용자가 느끼는 동작이 달라지는 변경
  - 패키지를 더할 때
  - `CLAUDE.md`의 규칙 문구를 고칠 때
- 🚫 Never:
  - Core Data 모델을 고친다.
  - `Danogotchi/App/Secret/`을 읽거나 복사한다.
  - PR을 머지하거나 자동 머지를 건다.
  - UI 테스트 시나리오를 지운다.
  - Unit·Integration·UI 테스트에서 실제 API를 호출한다.
  - 화면 진입 기록 이름을 바꾼다.

## 성공 기준 (Success criteria)

- **남는 UIKit:** `grep -rl "^import UIKit" Danogotchi`의 결과가 설계 "남는 UIKit" 표의 파일뿐이다.
- **빠진 패키지:**
  - `grep -rlE "^import (RxSwift|RxCocoa|RxRelay|SnapKit|Toast|IQKeyboardManagerSwift)" Danogotchi DanogotchiTests`의 결과가 0개다.
  - `Package.resolved`에 RxSwift, SnapKit, Toast-Swift, IQKeyboardManager가 없다.
- **지운 화면 전환 코드:** `Danogotchi/`에 `Coordinator`, `UINavigationController`, `UIHostingController`, `SceneDelegate`, `.storyboard`가 없다. `Info.plist`에 `UILaunchScreen`이 있고 `UISceneDelegateClassName`이 없다.
- **단위 테스트:** `test -testPlan Unit`과 `test -testPlan Integration`이 통과한다. 기존 RxSwift ViewModel 테스트 92개의 시나리오가 대응표에서 모두 새 테스트에 이어진다.
- **UI 테스트:**
  - `test -only-testing:DanogotchiUITests`(재시도 1회)가 통과한다. 테스트는 43개이고, 이름은 마이그레이션 전과 같다.
  - 테스트 본문에 `app.` 쿼리가 없고 화면 객체만 쓴다.
- **린트·포맷:** SwiftLint, `swiftformat --lint`가 통과한다. 허용 목록 밖 Feature 파일에 `import UIKit`을 넣으면 SwiftLint 오류가 난다.
- **직접 확인:** MobileBuildMCP로 A1~A19를 직접 조작해 확인하고 스크린샷을 남긴다.
- **화면 진입 기록:** 같은 조작에서 DEBUG 로그 `screen: <이름>`의 순서가 마이그레이션 전에 남긴 기록과 같다.
- **비교 자료:** `docs/records/swiftui-migration.md`에 비교 자료 표의 항목이 모두 있다.

## 우려사항 (Areas of concern)

1. **단어 카드 무한 페이징(가장 위험):**
   - iOS 17 SwiftUI에는 스크롤이 멈춘 순간을 알려 주는 API(`onScrollPhaseChange`, iOS 18)가 없다.
   - `scrollPosition(id:)` 변화로 멈춤을 판단하고 가운데로 옮기면, 넘기는 도중에 위치가 튀거나 애니메이션이 끊길 수 있다.
   - 대응: plan 첫 단계에서 시험한다. 안 되면 사용자에게 대안(UIKit 감싸기 유지, iOS 18 이상에서만 개선 등)을 묻는다.
2. **화면 진입 기록 시점:**
   - SwiftUI `onAppear`는 UIKit `viewDidAppear`와 불리는 때가 다르다.
   - 특히 전체 화면 모달이 닫힐 때 아래 화면의 `onAppear`는 불리지 않는다. `onDismiss`로 보완하지만, 빠뜨리면 Amplitude `screen_viewed` 수가 줄어 v2.6.0 전후 데이터가 어긋난다.
   - `NavigationStack`에서 pop으로 돌아올 때 `onAppear`가 다시 불리는지도 확인해야 한다.
3. **화면 모드 첫 프레임:**
   - 지금은 창을 보이기 전에 저장된 화면 모드를 적용한다.
   - SwiftUI `App`에서는 창이 앱 코드보다 늦게 만들어진다. 그래서 적용이 늦으면 첫 프레임이 시스템 모드로 그려졌다가 바뀔 수 있다(A15).
4. **창·화면 크기를 받는 시점:**
   - `AppDIContainer`는 지금 `SceneDelegate`에서 창과 화면 픽셀 크기를 받아 만들어진다. 테마 이미지 크기와 배경 최대 크기에 쓴다.
   - SwiftUI `App`의 init 시점에는 둘 다 없다. 컨테이너를 만드는 시점과 방법을 plan에서 정해야 한다.
   - v2.6.0 후속 변경(#71): `UIScreen.main`을 쓰지 않는다. `ScreenSizeReader`가 루트 화면 크기 × `displayScale`을 `ScreenSize`에 기록하고, 쓰는 곳은 쓸 때 읽는다.
5. **dependency를 빠뜨렸을 때:**
   - live 값이 없다는 경고는 Debug 빌드에만 나온다. Release 빌드는 알리지 않고 unimplemented 값을 쓴다(swift-dependencies `DependencyValues.swift:520`, `:613`).
   - unimplemented 값을 부르면 endpoint에 따라 다르게 동작한다.
     - throws: 에러(`Unimplemented`)를 던진다.
     - Void 반환: 아무 일도 하지 않는다.
     - Optional 반환: `nil`을 돌려준다.
     - 그 밖의 반환: 선언한 기본값을 돌려준다.
   - 그래서 live 값을 하나라도 빠뜨리면 그 기능은 오류 화면을 보이거나 소리 없이 동작하지 않는다.
   - 빠뜨릴 수 있는 곳은 두 가지다.
     - 클라이언트를 live 값을 넣는 함수에 더하지 않은 경우
     - Store를 만드는 곳에서 그 함수를 부르지 않은 경우. 전환 기간에는 Coordinator마다 Store를 만든다.
   - 대응:
     - live 값을 넣는 함수를 하나로 두고, 모든 클라이언트가 채워지는지 확인하는 단위 테스트를 둔다. 테스트 안에서는 unimplemented 값을 부르면 테스트가 실패한다.
     - Store를 만드는 곳을 확인하는 방법은 plan에서 정한다.
6. **모달 중첩:**
   - 학습 흐름은 전체 화면 모달 위에 전체 화면 모달이 뜨고, 한 번에 둘 다 닫히며, 루트를 애니메이션 없이 바꾼다.
   - SwiftUI에서 중첩된 `fullScreenCover`를 한 번에 닫을 때 화면이 깜빡이거나 순서가 꼬일 수 있다.
7. **모달이 뜬 직후 사진 선택기 열기:**
   - 지금은 Coordinator가 전환 애니메이션이 끝난 뒤 사진 선택기를 연다.
   - SwiftUI에서 첫 등장 액션으로 열면 전환 중에 열려고 해서 무시될 수 있다. 시험이 필요하다.
8. **UI 테스트의 접근성 트리 차이:**
   - SwiftUI 요소가 UIKit과 다른 종류로 보이거나, 컨테이너의 식별자가 자식에게 퍼질 수 있다.
   - 숨김과 없음의 차이로 `isHittable` 단언이 달라질 수도 있다.
   - 화면 객체가 흡수하지만, 단언 자체를 바꿔야 하면 사용자에게 묻는다.
   - 단어 카드 블러 픽셀 비교 테스트는 `Material`로 바꾼 뒤에도 라이트·다크가 같아야 통과한다.
9. **스프라이트 성능과 선명도:** `CALayer` 애니메이션은 GPU가 프레임을 바꿨다. `TimelineView`는 매 프레임 View를 다시 계산한다. 펫·날씨가 동시에 움직이는 펫 화면에서 CPU 사용량과 픽셀아트 선명도를 확인해야 한다.
10. **흐름별 병렬 작업 충돌:**
    - `Localizable.xcstrings`, 공용 컴포넌트, DI 파일을 여러 브랜치가 함께 고친다.
    - 배경 테마 검색과 내 사진 테마는 온보딩과 설정이 함께 쓴다. 공용 준비 작업을 먼저 합치지 않으면 충돌이 커진다.
11. **이미 SwiftUI인 기능도 바뀐다:** 캘린더, 학습 통계, 내 사진 테마도 의존성과 화면 전환 방식이 바뀐다. 이 기능들의 기존 테스트(`TestStore`)도 같이 고쳐야 한다.
12. **CLAUDE.md 규칙과의 충돌:**
    - CLAUDE.md는 UI 테스트 파일 수정을 막는다. 이 spec은 이 작업에 한해 예외로 둔다(사용자 결정 2026-12-14).
    - 작업 뒤에도 CLAUDE.md 규칙은 그대로 두고, 화면 객체 규칙만 `docs/rules/test-types.md`에 더한다.
13. **바뀌는 모습:** 단어장 목록 제목, 단어 카드 블러, 세그먼트·스위치·리스트 셀처럼 SwiftUI 기본 컴포넌트로 바뀌는 부분의 모습이 조금 달라진다.
14. **클라이언트 클로저가 UseCase를 캡처한다:**
    - 클라이언트는 `Sendable`이어야 하고(`TestDependencyKey`의 `Value: Sendable`), live 클로저는 UseCase를 캡처한다.
    - Domain·Data의 UseCase·Repository 타입은 대부분 `Sendable`이 아니다(선언 74곳 중 `Sendable`을 쓴 파일은 9개, 대부분 엔티티).
    - 이번 작업은 Swift 5 모드라 컴파일 오류가 나지 않는다. 지금 TCA 화면도 같은 방식이다(`MainDIContainer.makeCalendarFeature`).
    - Swift 6 언어 모드에서는 컴파일 오류가 되므로, 대응 방법(`@MainActor`, actor, `@unchecked Sendable` 등)은 다음 작업(Swift 6 도입)에서 정한다.
      - v2.6.0 후속 변경(#61): Swift 6 언어 모드로 올리며 격리를 정리했다.
    - 스레드: `.run` effect는 메인 스레드 밖에서 클라이언트를 부를 수 있다. 단어장·펫 Repository는 `viewContext`로 만들어지므로, live 클로저가 이 Repository를 메인 스레드에서 부르는지 plan 1-4에서 확인한다.

## 기각한 대안 (Rejected alternatives)

- **화면만 SwiftUI로 바꾸고 Coordinator 유지:** intent 범위(화면 전환, 앱 진입점)를 채우지 못한다.
- **TCA 대신 `@Observable` ViewModel:** intent 제약("지금과 같이 TCA 방식")에 어긋난다.
- **init 클로저 주입 유지:** `@Reducer enum` Path·Destination과 함께 쓸 수 없다. 내비게이션을 손으로 짜면 TCA 내비게이션 도구를 쓰지 못한다.
- **Domain UseCase 프로토콜을 그대로 dependency로 등록:**
  - 프로토콜마다 테스트용 unimplemented 구현을 손으로 써야 한다.
  - 지금 TCA 화면의 클로저 모양과도 다르다.
- **화면을 먼저 모두 옮기고 화면 전환을 나중에 한꺼번에 바꾸기:** 화면마다 UIKit Coordinator에 붙이는 임시 코드를 썼다가 다시 지워야 한다.
- **전체를 PR 하나로:** 리뷰할 양이 너무 많다. 중간에 문제가 생기면 되돌리기 어렵다.
- **UI 테스트 수정 금지 유지:** 워터폴·카드 페이징처럼 `List`로 만들 수 없는 화면이 기존 요소 종류를 맞출 수 없다.
- **식별자 기준으로 쿼리만 수정, 화면 객체 없음:** 다음에 화면이 바뀌면 테스트 파일 여러 곳을 다시 고쳐야 한다(사용자 결정 2026-12-14).
- **스냅샷 테스트 도입:** 새 패키지가 필요하다. 이번 목표(동작 유지 확인)는 기존 UI 테스트와 `TestStore`로 충분하다.
- **화면 모드를 `preferredColorScheme`로 적용:** UIKit이 띄우는 메일 작성·Safari에 닿지 않는다. "시스템"으로 되돌릴 때 반영되지 않는 문제가 알려져 있어 A15·A16을 지키기 어렵다.
- **사진 자르기를 SwiftUI 제스처로 다시 만들기:** iOS 17에는 확대되는 `ScrollView`가 없다. 확대 한계, 튕김, 영역 제한을 손으로 다시 만들어야 하고 기존 `PhotoCropScrollViewTests` 8개가 확인하는 동작을 잃을 위험이 크다.
- **단어 카드를 페이지 스타일 `TabView`를 돌려서 만들기:** 회전 변환이 접근성 트리와 UI 테스트의 좌표를 바꾼다.
- **단어 카드 무한 반복을 빼고 끝이 있는 목록으로:** 사용자가 느끼는 동작이 바뀐다.
- **LaunchScreen storyboard 유지:** intent 결정(2026-12-14). storyboard가 남아 "UIKit 관련 코드 전부"를 채우지 못한다.
- **지금 바로 앱 안 스플래시 화면 추가:** intent 결정(2026-12-14). 새 화면과 대기 시간이 생겨 동작이 바뀐다. 루트 단계 상태로 나중에 더할 수 있다.

## intent의 열린 질문 처리 (Open questions)

- UI 테스트 방식 → 확정: 이 작업에 한해 UI 테스트 파일 수정을 허용하고 화면 객체를 도입한다. 테스트 이름·시나리오·단언은 바꾸지 않는다(사용자 결정 2026-12-14). 설계 "UI 테스트".
- 작업 단위와 순서 → 확정: 흐름 단위로 나눈다. 다음으로 넘김: 공용 준비 작업 범위, 흐름 순서, 병렬 워크트리 여부는 plan에서 정한다.
- 중간 상태 → 확정: 흐름마다 화면과 그 흐름의 Coordinator를 함께 바꾸고, 아직 UIKit인 상위 Coordinator가 띄운다. 메인·루트·진입점은 마지막에 바꾼다.
- 출시 → 확정: v2.6.0에 한 번에 낸다. 흐름별 PR은 `develop/v2.6.0`에 차례로 합치고, 매 PR 뒤에도 앱은 동작한다.
- 옮기기 어려운 동작 → 확정: 설계 "옮기기 어려운 동작" 표. 단어 카드 무한 페이징만 plan 첫 단계 시험 뒤 확정한다(우려사항 1).
- 모달을 닫은 뒤 갱신 → 확정: `MainFeature`가 destination이 닫히는 것을 받아 단어 둘러보기에 새로고침을 보낸다.
- 화면 진입 기록 → 확정: 기존 이름을 유지한다(사용자 결정 2026-12-14). 시점도 지금과 같게 한다.
- 디자인 토큰 → 확정:
  - SwiftUI `Color`·`Font` 토큰으로 바꾸고 `UIColor`·`UIFont` 토큰은 지운다. 남는 UIKit 파일 중 토큰을 쓰는 파일은 없다(2026-12-14 확인).
  - Dynamic Type은 화면별로 지금 동작을 유지한다(사용자 결정 2026-12-14).
    - v2.6.0 후속 변경(#76): 모든 화면이 글자 크기 설정을 따르도록 바꿨다.
- 기존 문제 → 확정:
  - 단어 카드 배경색은 지금처럼 둔다(사용자 결정 2026-12-14).
  - 실행되지 않는 코드는 옮기지 않는다.
- 비교 자료 → 확정: 설계 "비교 자료" 표의 항목을 `docs/records/swiftui-migration.md`에 남긴다.
- (추가 결정) LaunchScreen 배경색 → 확정: `backgroundColor` 에셋이다. 모든 화면의 기본 배경색이라, 나중에 스플래시를 넣어도 화면이 끊기지 않는다.

## 승인 (Sign-off)

2026-12-14 Maekiee
