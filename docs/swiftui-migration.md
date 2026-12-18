# SwiftUI 마이그레이션 전후 비교

UIKit+RxSwift 화면을 SwiftUI+TCA로 옮기며 전후를 비교한 자료다. 기능 문서는 `docs/intents/006-swiftui-migration/`에 있다.

## 측정 조건

- 로컬: Xcode 27.2, iPhone 17 시뮬레이터(iOS 27.2), `Danogotchi-dev` 스킴
- "전"은 2026-12-14, `develop/v2.6.0`(`eb0b704`)에 화면 진입 로그만 더한 상태다.
- "후"는 2026-12-15, `refactor/swiftui-app`(`3d520aa`, plan 3-4까지 끝낸 상태)다.
- 줄 수와 파일 수는 `Danogotchi/App/Secret/`을 뺀 값이다.

## 코드 규모

| 레이어 | 전: 파일 | 전: 줄 | 후: 파일 | 후: 줄 |
|---|---|---|---|---|
| App | 19 | 1,493 | 17 | 1,097 |
| Feature | 86 | 8,750 | 102 | 6,947 |
| DesignSystem | 19 | 780 | 27 | 879 |
| Core | 7 | 343 | 7 | 343 |
| Data | 41 | 1,747 | 41 | 1,747 |
| Domain | 91 | 2,257 | 91 | 2,257 |
| Util | 8 | 300 | 8 | 300 |
| 합계 | 271 | 15,670 | 293 | 13,570 |

- 세는 방법: `find Danogotchi/<레이어> -name '*.swift' -not -path '*/Secret/*'`의 파일 수와 `wc -l` 합

## import 파일 수

| import | 전 | 후 |
|---|---|---|
| `UIKit` | 65 (App 9, Feature 39, DesignSystem 14, Data 1, Util 2) | 8 (App 3, Feature 1, DesignSystem 1, Data 1, Util 2) |
| `RxSwift`·`RxCocoa` | 30 (Feature 29, DesignSystem 1) | 0 |
| `SnapKit` | 23 (Feature 22, DesignSystem 1) | 0 |
| `Toast` | 1 | 0 |
| `IQKeyboardManagerSwift` | 1 | 0 |
| `SwiftUI` | 30 (App 2, Feature 28) | 77 (App 1, Feature 62, DesignSystem 14) |
| `ComposableArchitecture` | 9 (App 2, Feature 7) | 67 (App 9, Feature 58) |

- 세는 방법: `grep -rlE --include='*.swift' --exclude-dir=Secret '^import <이름>' Danogotchi | wc -l`
- "후"의 `UIKit` 8개 가운데 7개는 spec "남는 UIKit" 표의 파일이다. 나머지 하나는 `App/DI/AppEnvProvider.swift`(문의 메일 본문의 기기·OS 버전에 `UIDevice`를 씀)로, 표에 없어 사용자 결정을 기다린다.
  - v2.6.0 후속 변경: `AppEnvProvider`·`AppearanceMode+Style`(#65), `ImageDecoder`·`RemoteImageLoader`(#63), `ThemeImageRenderer`(#72)에서 UIKit을 없애, 2026-12-18 `develop/v2.6.0`에서는 3개(`AppDelegate`, `WindowAppearanceApplier`, `PhotoCropView`)다. 위 표의 "후"는 3-4 기준 값이라 그대로 둔다.

## 패키지

| | 전 | 후 |
|---|---|---|
| 직접 의존 패키지 | 8 (SnapKit, RxSwift, Toast-Swift, IQKeyboardManager, firebase-ios-sdk, swift-composable-architecture, SwiftLintPlugins, Amplitude-Swift) | 4 (firebase-ios-sdk, swift-composable-architecture, SwiftLintPlugins, Amplitude-Swift) |
| `Package.resolved` pins | 42 | 31 |

- 직접 의존은 `project.pbxproj`의 `XCRemoteSwiftPackageReference` 수다.

## 빌드와 앱 크기

| 항목 | 전 | 후 |
|---|---|---|
| 클린 빌드 (Debug, 3회) | 36 / 30 / 30초, 중앙값 30초 | 33 / 28 / 28초, 중앙값 28초 |
| Release `.app` 크기 | 91.8MB (실행 파일 51.9MB, arm64) | 87.5MB (실행 파일 47.9MB, arm64) |

- 클린 빌드: `xcodebuild … clean` 뒤 `xcodebuild … build`에 걸린 시간이다. 패키지도 다시 빌드한다.
- 앱 크기: `xcodebuild … -configuration Release ONLY_ACTIVE_ARCH=YES build`로 만든 시뮬레이터용 `Danogotchi.app`의 `du -sk` 값(93,956KB)이다. "후"는 89,612KB다.

## 테스트 수와 시간

| 실행 | 전: 테스트 수 | 전: 시간 | 후: 테스트 수 | 후: 시간 |
|---|---|---|---|---|
| Unit 플랜 | 375 (통과 368, 예상된 실패 7) | 6.7 / 5.8 / 5.8초, 중앙값 5.8초 | 415 (통과 408, 예상된 실패 7) | 8.0 / 6.8 / 6.8초, 중앙값 6.8초 |
| Integration 플랜 | 99 | 4.4 / 4.4 / 4.3초, 중앙값 4.4초 | 100 | 6.7 / 4.3 / 4.3초, 중앙값 4.3초 |
| UI 전체 (`-only-testing:DanogotchiUITests`) | 43 (통과 42, 건너뜀 1) | 282.1초 | 43 (통과 42, 건너뜀 1) | 289.8초 |

- `build-for-testing` 한 번 뒤 `test-without-building`으로 실행했다.
- 시간: `xcrun xcresulttool get test-results summary`의 `finishTime - startTime`
- UI 전체는 테스트 플랜 설정대로 시뮬레이터 클론에 나눠 돌았고, `-retry-tests-on-failure -test-iterations 2`를 붙였다. 건너뜀 1개는 `LiveSmokeUITests`다.
- 파일 수: "전" `DanogotchiTests` 97개 9,467줄, `DanogotchiUITests` 12개 1,290줄. "후" `DanogotchiTests` 105개 9,660줄, `DanogotchiUITests` 27개 1,696줄(화면 객체 `Screens/` 포함)
- "후"의 UI 전체에서 재시도한 테스트는 없다.

## 테스트 방식

| 전 | 후 |
|---|---|
| RxSwift ViewModel 테스트 92개(14개 파일): 입력 Relay에 값을 넣고 출력 Driver를 모아 확인 | `<화면>FeatureTests`의 `TestStore` 테스트: 액션을 보내고 State와 받은 액션을 확인. 의존성은 `withDependencies`로 넣는다 |
| Coordinator 테스트 8개: 화면 타입과 `modalPresentationStyle`을 확인 | `QuizFlowFeatureTests`·`SettingFlowFeatureTests`·`AppFeatureTests`: `path`·`destination`·`phase` State를 확인 |
| 스프라이트 `CALayer` 테스트 7개: 레이어에 붙은 `CAKeyframeAnimation`을 확인 | `SpriteAnimationTests` 6개: 시각별 프레임 번호를 주는 순수 함수를 확인 |
| `WaterfallLayoutTests` 5개 | `WaterfallColumnsTests` 2개. UIKit 레이아웃 구조만 보던 3개는 지웠다 |
| UI 테스트 43개: 테스트 본문에서 `app.` 쿼리로 요소를 찾음 | 같은 43개(이름·시나리오·단언 유지). 요소 찾기는 `DanogotchiUITests/Screens/` 화면 객체에 둔다 |

- 테스트별 대응은 `docs/intents/006-swiftui-migration/plan.md`의 "테스트 대응표"에 있다.
- SwiftUI 요소가 XCUITest에서 어떤 종류로 보이는지는 아래 "시험 결과 (b)" 표에 있다.

## 화면 진입 기록 기준

마이그레이션 전에 `CrashReporter.screenDidAppear`가 불리는 순서다. 화면을 옮긴 뒤 같은 조작에서 순서가 같아야 한다(spec A18, A19).

### 모으는 방법

- `screenDidAppear`가 DEBUG 빌드에서 `AppLogger.ui`로 `screen: <이름>`을 남긴다.
- UI 테스트를 하나씩 돌리면서 시뮬레이터 로그에서 그 줄만 모은다.

```sh
xcrun simctl spawn <UDID> log stream --level debug --style compact \
  --predicate 'subsystem BEGINSWITH "com.maekie.Danogotchi" AND category == "UI" AND eventMessage BEGINSWITH "screen:"' > screen.log &
xcodebuild -project Danogotchi.xcodeproj -scheme Danogotchi-dev -destination 'platform=iOS Simulator,id=<UDID>' \
  test-without-building -only-testing:DanogotchiUITests/<클래스>/<테스트> -parallel-testing-enabled NO
kill %1
grep -oE 'screen: [A-Za-z0-9_]+' screen.log
```

- UI 테스트가 다루지 않는 경로는 MobileBuildMCP로 직접 조작하며 같은 로그를 모았다.

### 규칙

아래 표에서 읽은 지금 동작이다.

- 화면이 처음 나타날 때 기록한다.
- push한 화면에서 뒤로 돌아오면 아래 화면을 다시 기록한다. 예: 학습 통계 → 캘린더, 단어 추가 → 단어장 상세
- 전체 화면으로 뜬 기능을 닫으면 단어 둘러보기를 다시 기록한다.
- 시트(단어 상세), 알림, 액션 시트를 닫을 때는 기록하지 않는다.
- 설정에서 개인정보처리방침(Safari)을 닫으면 `SettingTabViewController`를 다시 기록한다.
- 학습 완료에서 "계속 학습하기"나 "틀린 문제 다시 풀기"를 누르면 `QuizViewController`가 두 번 기록된다.
- 학습 완료에서 학습을 끝내면 `QuizViewController` 없이 바로 `ExploreVocabViewController`가 기록된다.
- 학습 통계 바로 시작 인자로 띄운 테스트(`StudyStatsUITests`)는 `CalendarView`부터 기록된다.

### UI 테스트별 순서

표에서는 `ViewController`를 `VC`로 줄여 적었다. 2026-12-14, 43개 모두 통과한 실행에서 모았다.

**`CalendarUITests`**

| 테스트 | `screen:` 순서 |
|---|---|
| `test_opensOnTodayAndDateTapShowsDailyWordsAndDetail` | ExploreVocabVC → CalendarView → CalendarWordDetailView |
| `test_monthSheetPicksPastMonthAndStopsAtOldestYear` | ExploreVocabVC → CalendarView |
| `test_swipeMovesMonthButNotIntoFuture` | ExploreVocabVC → CalendarView |
| `test_emptyStateKeepsStatsButtonAndMovesToPastMonths` | ExploreVocabVC → CalendarView → StudyStatsView |
| `test_failureShowsRetryAndKeepsStatsButton` | ExploreVocabVC → CalendarView → StudyStatsView |

**`ExploreNavigationUITests`**

| 테스트 | `screen:` 순서 |
|---|---|
| `test_studyStatsOpensFromExploreAndCloseReturns` | ExploreVocabVC → CalendarView → StudyStatsView → ExploreVocabVC |
| `test_statsBackReturnsToCalendarAndCalendarCloseReturns` | ExploreVocabVC → CalendarView → StudyStatsView → CalendarView → ExploreVocabVC |
| `test_speakButtonOnVisibleCardIsTappable` | ExploreVocabVC |
| `test_wordCardBlurLooksSameInLightAndDark` | ExploreVocabVC → SettingTabVC → ExploreVocabVC → SettingTabVC → ExploreVocabVC |

**`LiveSmokeUITests`**

| 테스트 | `screen:` 순서 |
|---|---|
| `test_live_onboardingWithRealThemeAndServerVocabsReachesQuiz` | (건너뜀) |

**`OnboardingFlowUITests`**

| 테스트 | `screen:` 순서 |
|---|---|
| `test_interestSelectionEnablesNextAndOpensThemeSearch` | OnboardingInterestVC → SearchThemeVC |
| `test_eggAndNameScreensFinishOnboardingIntoMain` | EggSelectionVC → OnboardingPetNameVC → ExploreVocabVC |
| `test_themeSearchSelectAndSubmitContinuesToEggSelection` | OnboardingInterestVC → SearchThemeVC → EggSelectionVC |
| `test_scrollingThemeResultsLoadsNextPage` | OnboardingInterestVC → SearchThemeVC |

**`PetUITests`**

| 테스트 | `screen:` 순서 |
|---|---|
| `test_careRaisesStatChangesMoodAndDisablesFullStat` | ExploreVocabVC → PetVC |
| `test_debugLevelButtonsMoveLevelAndCloseReturnsToExplore` | ExploreVocabVC → PetVC → ExploreVocabVC |
| `test_levelUpButtonRaisesLevelWhenExperienceIsFull` | ExploreVocabVC → PetVC |
| `test_deadPetShowsReviveAndReviveRestoresPet` | ExploreVocabVC → PetVC |
| `test_weatherBackgroundFollowsCurrentWeather` | ExploreVocabVC → PetVC |

**`PhotoThemeOnboardingUITests`**

| 테스트 | `screen:` 순서 |
|---|---|
| `test_myPhotoOpensModalAndAutoPresentsPickerOnce` | OnboardingInterestVC → SearchThemeVC → PhotoThemeView |
| `test_closeReturnsToSearchTheme` | OnboardingInterestVC → SearchThemeVC → PhotoThemeView → SearchThemeVC |
| `test_pickerButtonReopensPicker` | OnboardingInterestVC → SearchThemeVC → PhotoThemeView |
| `test_pickingPhotoAndConfirmingSavesThemeAndContinues` | OnboardingInterestVC → SearchThemeVC → PhotoThemeView → SearchThemeVC → EggSelectionVC |

**`QuizFlowUITests`**

| 테스트 | `screen:` 순서 |
|---|---|
| `test_closeAsksConfirmationAndOnlyConfirmLeavesQuiz` | ExploreVocabVC → QuizVC → ExploreVocabVC |
| `test_finishingQuizShowsResultAndContinueRestartsBeforeEnding` | ExploreVocabVC → QuizVC → CompleteQuizVC → QuizVC → QuizVC → CompleteQuizVC → ExploreVocabVC |
| `test_wrongAnswersOfferRetryOfIncorrectWords` | ExploreVocabVC → QuizVC → CompleteQuizVC → QuizVC → QuizVC |
| `test_saveFailureShowsRetryAndRetryContinues` | ExploreVocabVC → QuizVC |

**`SettingUITests`**

| 테스트 | `screen:` 순서 |
|---|---|
| `test_settingListShowsSectionsAndReminderToggleSurvivesReopen` | ExploreVocabVC → SettingTabVC → ExploreVocabVC → SettingTabVC |
| `test_inquiryWithoutMailAccountShowsGuidance` | ExploreVocabVC → SettingTabVC |
| `test_searchThemeMenuOpensThemeScreenAndBackReturns` | ExploreVocabVC → SettingTabVC → SearchThemeVC → SettingTabVC → ExploreVocabVC |
| `test_privacyPolicyOpensInAppBrowserAndCloseReturns` | ExploreVocabVC → SettingTabVC → SettingTabVC |
| `test_appearanceSegmentFitsInRowAndKeepsSelection` | ExploreVocabVC → SettingTabVC → ExploreVocabVC → SettingTabVC |

**`StudyStatsUITests`**

| 테스트 | `screen:` 순서 |
|---|---|
| `test_sortMenuReordersFiltersAndShowsEmptyGuidance` | CalendarView → StudyStatsView → StudyStatsWordListView |
| `test_wordDetailKeepsSelectedSort` | CalendarView → StudyStatsView → StudyStatsWordListView → StudyStatsWordDetailView |
| `test_allWordsListOpensSameDetailCard` | CalendarView → StudyStatsView → StudyStatsWordListView → StudyStatsWordDetailView |
| `test_topicSelectionStaysAfterTouchEndsAndLegendSelects` | CalendarView → StudyStatsView |
| `test_partSelectionStaysAfterTouchEnds` | CalendarView → StudyStatsView |
| `test_emptyStatsShowsOnlyEmptyGuidance` | CalendarView → StudyStatsView |
| `test_failedStatsKeepsRetryControl` | CalendarView → StudyStatsView |

**`VocabBookEditUITests`**

| 테스트 | `screen:` 순서 |
|---|---|
| `test_addEditAndDeleteWordInMyBook` | ExploreVocabVC → LibraryVC → VocabBookDetailVC → AddVocabVC → VocabBookDetailVC → AddVocabVC → VocabBookDetailVC |

**`VocabBookFlowUITests`**

| 테스트 | `screen:` 순서 |
|---|---|
| `test_saveToggleReflectsInMyBook` | ExploreVocabVC → LibraryVC → VocabBookDetailVC → LibraryVC → ExploreVocabVC → LibraryVC → VocabBookDetailVC |
| `test_learningSeveralBooksAndTogglingOffRefreshesLibraryAndExplore` | ExploreVocabVC → LibraryVC → VocabBookDetailVC → LibraryVC → VocabBookDetailVC → LibraryVC → ExploreVocabVC |
| `test_saveToggleInBookDetailReflectsInMyBook` | ExploreVocabVC → LibraryVC → VocabBookDetailVC → LibraryVC → VocabBookDetailVC |

### 직접 조작한 경로

| 조작 | `screen:` 순서 |
|---|---|
| 단어 둘러보기 → 설정 → 배경 테마 변경하기 → 내 사진으로 지정 → 뒤로 → 뒤로 → 닫기 | ExploreVocabVC → SettingTabVC → SearchThemeVC → PhotoThemeView → SearchThemeVC → SettingTabVC → ExploreVocabVC |

- 문의하기의 메일 작성 화면은 시뮬레이터에 메일 계정이 없어 띄우지 못했다. 닫을 때 `SettingTabViewController`가 다시 기록되는지는 확인하지 못했다.
- spec A1~A19 가운데 화면이 바뀌는 조작은 위 UI 테스트와 이 경로에 모두 들어 있다. A5(데이터 준비 실패 알림), A8(카드 넘기기), A15~A17(화면 모드, 런치 화면)은 화면 진입 기록이 생기지 않는다.

### 마이그레이션 뒤 비교 (plan 3-5)

- 3-4까지 끝낸 빌드(`3d520aa`)로 UI 테스트 43개를 하나씩(재시도 없이) 돌려 같은 방법으로 모았다. 43개 모두 통과했고, `screen:` 순서가 위 표와 모두 같다.
- "직접 조작한 경로"도 다시 조작했다. 순서가 같다(내 사진 화면에서 사진 선택기가 한 번 자동으로 열린다).
- UI 테스트가 다루지 않는 인수 조건은 시뮬레이터에서 직접 확인했다.

| 인수 조건 | 확인한 것 |
|---|---|
| A5 | 데이터 준비를 한 번 실패시키는 임시 코드로 실행 → "데이터 준비 실패" 알림 → "재시도" → 단어 둘러보기. 임시 코드는 커밋하지 않았다 |
| A8 | 3-2에서 카드 20장을 빠르게 넘겨 위 45회·아래 25회 모두 한 장씩 넘어가고 끝에서 처음으로 이어졌다. 느리게(350pt/1초) 끌면 22회 중 3회가 제자리로 돌아왔다(전 화면과 비교하지 않음) |
| A15 | 시스템 라이트·앱 다크로 다시 실행하면 런치 화면 뒤 첫 프레임부터 다크다(3-3, 30fps 영상). 문의하기의 "메일 전송 실패" 알림과 개인정보 처리방침 Safari 화면이 다크다 |
| A1(업데이트) | main(`eb0b704`) 빌드를 새로 설치·실행해 scene 세션(`Default Configuration` / `Danogotchi.SceneDelegate`)을 만들고 세션 `userInfo`에 표식을 심은 뒤, 앱을 지우지 않고 이 브랜치 빌드를 덮어 설치했다. 표식이 남은 같은 세션에 `SwiftUI.AppSceneDelegate`가 붙고 창 1개에 온보딩 화면이 떴다. 앱을 종료한 뒤 설치한 경우와 백그라운드에 둔 채 설치한 경우 모두 같다(iOS 27.2) |
| A16 | 화면 모드를 "시스템"으로 되돌리고 설정을 닫으면 단어 둘러보기가 라이트다 |
| A17 | Release `.app`에 `.storyboardc`가 없다 |
| A23 | Feature 파일에 `import UIKit`을 넣으면 `uikit_in_presentation` 오류가 난다(넣어 보고 되돌림) |

- **확인하지 못한 것:**
  - iOS 17: 런타임을 설치하지 못해 실행하지 못했다. 단어 카드의 iOS 17 경로(0.35초 뒤 가운데로 옮김)와 위 업데이트 설치도 iOS 17에서는 실행해 보지 못했다.
  - iOS 26.5: `swift-collections` 1.7.0이 이 OS에서 실행 직후 죽는 문제(아래 "시험 중에 찾은 문제")가 남아 있어 확인하지 못했다.
  - 메일 작성 화면: 시뮬레이터에 메일 계정이 없어 띄우지 못했다.
  - 앱스토어 리뷰 링크, 실제 기기의 CPU 사용량
- **전과 달라진 것:**
  - 온보딩 → 메인: 메인은 0.3초에 걸쳐 나타나지만 온보딩 화면은 서서히 사라지지 않고 바로 빠진다.
  - 단어 카드: 블러가 `Material`이라 전보다 불투명하게 보인다(spec에서 받아들인 차이).
  - 단어 둘러보기 위에 전체 화면 기능이 떠 있는 동안 아래의 단어 카드는 접근성 트리에서 뺀다.
  - 캘린더·학습 통계: 다른 앱에 다녀오면 새로 고친다(전에는 `UIHostingController` 안에서 `scenePhase`가 바뀌지 않아 새로 고치지 않았다).

## 시험 결과 (plan 0-2)

2026-12-14에 버리는 브랜치 `spike/swiftui-migration`에서 시험했다. 시험 코드는 합치지 않는다.

### 시험 환경

- iPhone 17 시뮬레이터, iOS 27.2와 iOS 26.5
- **iOS 17은 확인하지 못했다.** Xcode 27.2의 `xcodebuild -downloadPlatform iOS -buildVersion <버전>`이 17.0~17.5와 18.0·18.6을 모두 "not available for download"로 거절했다.
- 시험 화면은 실행 인자로 띄우고, 임시 XCUITest가 요소와 좌표를 읽어 출력했다. 앱 쪽 순서는 `AppLogger.ui` 로그로 봤다.
- iOS 26.5에서는 지금 `Package.resolved`로 빌드한 앱이 실행 직후 죽어서(아래 "시험 중에 찾은 문제"), 시험 브랜치에서만 `swift-collections`를 1.7.7로 올려 시험했다.

### 결과 요약

| | 항목 | 결과 | 뒤 단계에 주는 영향 |
|---|---|---|---|
| (a) | 단어 카드 무한 페이징 | 된다 (iOS 26.5, 27.2) | 3-2에서 이 방식으로 만든다 |
| (b) | XCUITest 요소 종류 | 단언을 바꿀 곳은 없다. 쿼리만 바뀐다 | 1-1과 흐름 단계의 화면 객체 기준 |
| (c) | 중첩 `fullScreenCover` | 한 번에 닫힌다 | 없음 |
| (d) | 사진 선택기 자동 열기 | 두 경우 모두 한 번 열린다 | 없음 |
| (e) | `onAppear` 시점 | spec의 가정과 같다 | 없음 |
| (f) | 화면 모드 첫 프레임 | 창이 보이는 순간 적용하면 첫 그리기부터 다크다 | 3-3의 컨테이너·화면 모드 방식 |
| (g) | IQKeyboardManager | SwiftUI 입력 화면에서 위쪽이 밀린다. 꺼도 UIKit 입력 화면 3개는 가려지지 않는다 | 제거를 1-5로 당긴다 |
| (h) | live 클라이언트를 앱 시작에서 넣기 | 된다. 테스트로 새지 않는다 | 1-4를 이 방식으로 바꾼다 |

### (a) 단어 카드 무한 페이징

- **방법:** 카드 3벌을 `LazyVStack`에 넣고 `scrollTargetBehavior(.paging)`과 `scrollPosition(id:)`를 쓴다. 가장자리 벌에서 멈추면 같은 카드의 가운데 벌로 애니메이션 없이 옮긴다.
- **멈춘 때를 아는 방법 두 가지를 모두 시험했다.**
  - iOS 17 API만 쓰는 방식: 위치가 바뀐 뒤 0.35초 동안 더 바뀌지 않으면 옮긴다.
  - iOS 18 이상: `onScrollPhaseChange`가 `.idle`이 되면 옮긴다. 지금 UIKit의 `didEndDecelerating`과 같은 때다.
- **확인한 것 (두 방식, 두 OS 모두 같음):**
  - 카드 3장에서 위로 7번, 아래로 5번 넘기면 매번 한 장씩 넘어가고 끝에서 처음으로 이어진다.
  - 가운데 벌로 옮기는 순간의 스크롤 위치 변화는 정확히 `카드 수 × 화면 높이`이고, 옮기기 직전 위치는 화면 높이의 배수다. 즉 멈춘 뒤에만 옮긴다.
  - 카드 2장에서 8번 연속으로 넘겨도 끝에 걸리지 않는다.
  - 카드 1장이면 스크롤되지 않는다.
  - 접근성 스크롤로 한 장씩 넘어가고 가운데 벌 이동도 동작한다. XCUITest가 화면 밖 버튼을 탭하려고 접근성 스크롤을 쓴 것으로 확인했다.
- **확인하지 못한 것:**
  - VoiceOver를 켜고 직접 넘겨 보지 않았다.
  - XCUITest의 연속 스와이프는 한 번에 0.9초쯤 걸린다. 사람이 0.35초 안에 다시 넘기는 빠른 연속 넘기기는 재현하지 못했다. 지금 UIKit도 3벌이고 멈춘 뒤에 옮기므로 끝에 닿는 조건은 같다.
  - iOS 17에서 `scrollPosition(id:)`가 같은 식으로 동작하는지 모른다.
- **화면 객체에 주는 영향:** 이웃 카드가 트리에 함께 올라와 카드 안 버튼(`explore.speak`)이 3개 잡히고, 탭할 수 있는 것은 1개다. 화면 객체는 탭할 수 있는 요소를 골라야 한다.

### (b) XCUITest 요소 종류

| SwiftUI 요소 | XCUITest에서 보이는 것 |
|---|---|
| `List` | `collectionViews` 1개. 행은 `cells`. `tables`는 0개 |
| `List` 행의 `Text` | `staticTexts` |
| 행의 `Button`, `NavigationLink` | `buttons`. 라벨은 안쪽 글자를 ", "로 이은 것 |
| 식별자를 붙인 `HStack` | 자식마다 그 식별자가 붙는다(요소 2개) |
| `.accessibilityElement(children: .combine)` + 식별자 | `staticTexts` 1개. 라벨은 "title b, value b" |
| `Toggle` | `switches`. 값은 "0"·"1". 안에 `switches`가 하나 더 있다 |
| 이미지 세그먼트 `Picker` | `segmentedControls`. 안쪽 `buttons`의 라벨은 `accessibilityLabel`, 고른 것은 `isSelected` |
| 빈 `TextField` | `textFields`. `value`가 placeholder 문구다(UIKit과 같음) |
| `.accessibilityAddTraits(.isSelected)`, `.accessibilityValue` | `isSelected`가 true, `value`가 그 값 |
| `.disabled(true)` | `isEnabled`가 false |
| `if`로 뺀 버튼, `.hidden()` 버튼 | `exists`가 false |
| `.opacity(0)` 버튼 | `exists`는 true, `isHittable`은 false |
| 식별자만 붙인 `Color` | `otherElements`. `exists`가 true |
| `Image(systemName:)` | `images`. 라벨은 심볼의 번역된 이름 |
| 컨테이너에 식별자만 붙임 | 자식이 모두 그 식별자가 되고, 자식에 따로 붙인 식별자는 사라진다 |
| 컨테이너에 `.accessibilityElement(children: .contain)` + 식별자 | 컨테이너가 `otherElements` 1개가 되고 자식 식별자가 남는다 |
| `alert` | `alerts["제목"]`. 버튼 순서는 취소, 확인 |
| `confirmationDialog` | `sheets["제목"]`. 버튼은 동작 버튼만 있고 취소 버튼은 트리에 없다 |
| `NavigationStack` 뒤로 버튼 | `navigationBars`의 첫 `buttons`. 라벨은 앞 화면 제목, 식별자는 `BackButton`(UIKit과 같음) |
| `LazyVStack` 안 `Button`·`Text` | `buttons`·`staticTexts` |
| 식별자를 붙인 `ScrollView` | `scrollViews` |
| 툴바 `Button` | `buttons`. iOS 26.5에서는 같은 식별자의 `otherElements`가 하나 더 잡힌다 |

- **화면 객체를 쓸 때 지킬 것:**
  - `Toggle`은 바깥 요소를 탭하면 값이 바뀌지 않는다. 안쪽 `switches`를 탭한다.
  - 컨테이너에 식별자를 붙일 때는 `.accessibilityElement(children: .contain)`을 함께 쓴다.
  - `ScrollView` + `LazyVGrid`는 `collectionViews`·`cells`로 잡히지 않는다. 지금 `app.collectionViews`·`app.cells`를 쓰는 곳(테마 검색 결과, 관심 주제)은 식별자로 찾게 바꾼다.
  - `confirmationDialog`의 취소 버튼은 찾지 않는다. 지금 UI 테스트는 액션 시트의 취소를 누르지 않는다.
- **단언:** 지금 UI 테스트의 단언 가운데 바꿔야 하는 것은 찾지 못했다.

### (c) 중첩 `fullScreenCover`

- 퀴즈 위에 학습 완료를 띄운 상태에서 루트의 표시 상태를 끄면 둘이 한 번에 닫힌다. 두 `onDismiss`가 1ms 간격으로 불리고, 1.7초 안에 루트를 다시 탭할 수 있다.
- 닫은 뒤 다시 열 수 있고, 학습 완료만 닫으면 퀴즈가 남는다.
- 루트를 `if`로 바꾸면 애니메이션 없이 바로 바뀐다.

### (d) 사진 선택기 자동 열기

- `fullScreenCover`로 뜬 직후와 push된 직후, 첫 `onAppear`에서 `photosPicker`를 열면 두 경우 모두 열린다.
- 선택기를 닫은 뒤 다시 열리지 않는다(한 번만). 버튼으로는 다시 열린다.

### (e) `onAppear` 시점

| 조작 | 아래 화면의 `onAppear` | `onDismiss` |
|---|---|---|
| push한 화면에서 pop으로 돌아옴 | 다시 불린다 | — |
| `fullScreenCover`를 닫음 | 불리지 않는다 | 불린다 |
| `sheet`를 닫음 | 불리지 않는다 | 불린다 |
| `alert`를 닫음 | 불리지 않는다 | — |

- push된 화면 위의 `fullScreenCover`를 닫을 때도 그 화면의 `onAppear`는 불리지 않는다.
- spec 설계 "화면 진입 기록"의 방법(`onAppear` + `fullScreenCover(onDismiss:)`)을 그대로 쓴다.

### (f) 화면 모드 첫 프레임과 컨테이너

시스템은 라이트, 앱은 다크인 상태로 SwiftUI `App` 진입점을 실행했다.

- **실행 순서:** `App.init` → `didFinishLaunching` → 창 `didBecomeVisible` → scene 연결 → 루트 View `init` → 루트 `body` → `onAppear`
- **화면 크기:** `UIScreen.main.nativeBounds`는 `App.init`과 `didFinishLaunching`에서 이미 올바른 값(1206×2622)이다. 창은 이때 아직 없다.
  - v2.6.0 후속 변경(#71): `UIScreen.main`은 iOS 26에서 지원이 중단돼 쓰지 않는다. 루트 화면 크기 × `displayScale`이 같은 값(1206×2622)이다(iPhone 17, iOS 26.5·27.2).
- **화면 모드를 적용하는 때에 따른 차이:**

  | 적용하는 때 | 루트 `body`의 첫 `colorScheme` |
  |---|---|
  | `UIWindow.didBecomeVisibleNotification`에서 창에 적용 | 다크 |
  | 루트 `onAppear`에서 창에 적용 | 라이트였다가 2ms 뒤 다크 |
  | 루트에 `preferredColorScheme(.dark)` | 라이트였다가 2ms 뒤 다크 |

- 영상(60fps)으로는 세 방식 모두 라이트로 그려진 프레임이 보이지 않았다. 런치 화면이 덮고 있는 동안 바뀌기 때문이다.
- **정한 방식 (3-3):**
  - `AppDIContainer`는 `AppDelegate.didFinishLaunching`에서 `UIScreen.main.nativeBounds.size`로 만든다. 창은 받지 않는다.
    - v2.6.0 후속 변경(#71): 컨테이너는 크기 없이 만들고, `ScreenSizeReader`가 루트 화면 크기를 `ScreenSize`에 기록한다. 크기를 쓰는 곳은 쓸 때 읽는다.
  - `WindowAppearanceApplier`는 연결된 scene의 창에 적용하고, `UIWindow.didBecomeVisibleNotification`을 받아 새로 보이는 창에도 적용한다. 허용 목록 밖 `import UIKit`은 필요 없다.
- **주의:** `Info.plist`에 `UISceneDelegateClassName`이 남아 있으면 SwiftUI `App`으로 바꿔도 `SceneDelegate`가 불려 UIKit 창이 위에 뜬다. `AppDelegate`의 scene 설정 메서드만 고쳐서는 막히지 않았다.

### (g) IQKeyboardManager (iOS 27.2)

- **SwiftUI `TextField`를 `UIHostingController`로 띄웠을 때:** 입력칸 위치는 IQKeyboardManager를 켜든 끄든 같다. 켜져 있으면 화면 맨 위 내용이 35pt 더 올라가 상태 바 영역으로 들어간다(y 78 → 43).
- **IQKeyboardManager를 껐을 때 UIKit 입력 화면 3개:** 켰을 때와 좌표가 모두 같다.

  | 화면 | 입력칸 아래 끝 ~ 키보드 위 끝 | 버튼 |
  |---|---|---|
  | 펫 이름 | 390pt | `petName.done` 탭 가능 |
  | 배경 테마 검색 | 418pt | — |
  | 단어 추가(뜻) | 338pt | `addVocab.save` 탭 가능 |

- **확인하지 못한 것:**
  - iOS 26.5 시뮬레이터에서는 소프트웨어 키보드가 뜨지 않아 재지 못했다.
  - iPhone 17보다 작은 화면(iPhone SE 등)은 시뮬레이터가 없어 보지 못했다.

### (h) live 클라이언트를 앱 시작에서 한 번에 넣기

| 확인 | 결과 |
|---|---|
| `App.init` 또는 `didFinishLaunching`에서 `prepareDependencies`로 넣고, `withDependencies` 없이 만든 Store가 클라이언트를 부름 | live 값이 나온다 |
| 넣지 않고 부름 | 런타임 이슈 2개("has no live implementation", "Unimplemented")가 나고 기본값이 나온다 |
| 같은 클라이언트를 두 번 넣음 | 런타임 이슈 "has already been accessed or prepared"가 난다 |
| 같은 준비 안에서 실행 인자에 따라 UI 테스트 대체 값을 넣음 | 대체 값이 나온다 |
| 앱을 호스트로 도는 Swift Testing 테스트에서 값을 넣지 않고 부름 | unimplemented로 실패가 기록된다. 같은 프로세스의 앱 화면은 live 값을 쓴다 |
| 같은 조건의 XCTest 테스트 | unimplemented로 실패가 기록된다 |
| 테스트 안 `withDependencies` 대체 | 대체 값이 나온다 |
| SwiftUI `App` 진입점에서 Unit 플랜 전체 | 통과 (379개 = 기존 375 + 시험 4) |

- iOS 26.5에서도 앱 쪽 결과는 같다. 호스트 앱 테스트는 iOS 27.2에서만 돌렸다.
- **정한 방식 (1-4):** Store마다 `withDependencies`를 쓰지 않는다. 컨테이너를 만든 직후 `prepareDependencies { container.installLiveClients(into: &$0) }`를 한 번 부른다.

### 시험 중에 찾은 문제

- **지금 `Package.resolved`로 빌드한 앱이 iOS 26.5 시뮬레이터에서 실행 직후 죽는다.**
  - dyld 오류: `Symbol not found: _swift_initBorrow`
  - `swift-collections` 1.7.0의 `InternalCollectionsUtilities`가 이 심볼을 참조한다. 시험 코드가 없는 브랜치에서도 같다.
  - 시험 브랜치에서 1.7.7로 올리면 참조가 사라지고 정상 실행된다.
  - CI는 iOS 27.2에서만 돌아 잡히지 않는다. 이 문서의 작업 범위 밖이라 따로 고친다.
  - **고침 (2026-12-17, #62):** `develop/v2.6.0`에서 1.7.7로 올렸다. iOS 26.5에서 앱이 실행되고 단위·통합 테스트가 통과한다.
