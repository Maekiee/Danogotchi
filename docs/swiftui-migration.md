# SwiftUI 마이그레이션 전후 비교

UIKit+RxSwift 화면을 SwiftUI+TCA로 옮기며 전후를 비교한 자료다. 기능 문서는 `docs/intents/006-swiftui-migration/`에 있다.

## 측정 조건

- 로컬: Xcode 27.2, iPhone 17 시뮬레이터(iOS 27.2), `Danogotchi-dev` 스킴
- "전"은 2026-12-14, `develop/v2.6.0`(`eb0b704`)에 화면 진입 로그만 더한 상태다.
- 줄 수와 파일 수는 `Danogotchi/App/Secret/`을 뺀 값이다.

## 코드 규모

| 레이어 | 전: 파일 | 전: 줄 | 후: 파일 | 후: 줄 |
|---|---|---|---|---|
| App | 19 | 1,493 | | |
| Feature | 86 | 8,750 | | |
| DesignSystem | 19 | 780 | | |
| Core | 7 | 343 | | |
| Data | 41 | 1,747 | | |
| Domain | 91 | 2,257 | | |
| Util | 8 | 300 | | |
| 합계 | 271 | 15,670 | | |

- 세는 방법: `find Danogotchi/<레이어> -name '*.swift' -not -path '*/Secret/*'`의 파일 수와 `wc -l` 합

## import 파일 수

| import | 전 | 후 |
|---|---|---|
| `UIKit` | 65 (App 9, Feature 39, DesignSystem 14, Data 1, Util 2) | |
| `RxSwift`·`RxCocoa` | 30 (Feature 29, DesignSystem 1) | |
| `SnapKit` | 23 (Feature 22, DesignSystem 1) | |
| `Toast` | 1 | |
| `IQKeyboardManagerSwift` | 1 | |
| `SwiftUI` | 30 (App 2, Feature 28) | |
| `ComposableArchitecture` | 9 (App 2, Feature 7) | |

- 세는 방법: `grep -rlE --include='*.swift' --exclude-dir=Secret '^import <이름>' Danogotchi | wc -l`

## 패키지

| | 전 | 후 |
|---|---|---|
| 직접 의존 패키지 | 8 (SnapKit, RxSwift, Toast-Swift, IQKeyboardManager, firebase-ios-sdk, swift-composable-architecture, SwiftLintPlugins, Amplitude-Swift) | |
| `Package.resolved` pins | 42 | |

- 직접 의존은 `project.pbxproj`의 `XCRemoteSwiftPackageReference` 수다.

## 빌드와 앱 크기

| 항목 | 전 | 후 |
|---|---|---|
| 클린 빌드 (Debug, 3회) | 36 / 30 / 30초, 중앙값 30초 | |
| Release `.app` 크기 | 91.8MB (실행 파일 51.9MB, arm64) | |

- 클린 빌드: `xcodebuild … clean` 뒤 `xcodebuild … build`에 걸린 시간이다. 패키지도 다시 빌드한다.
- 앱 크기: `xcodebuild … -configuration Release ONLY_ACTIVE_ARCH=YES build`로 만든 시뮬레이터용 `Danogotchi.app`의 `du -sk` 값(93,956KB)이다.

## 테스트 수와 시간

| 실행 | 전: 테스트 수 | 전: 시간 | 후: 테스트 수 | 후: 시간 |
|---|---|---|---|---|
| Unit 플랜 | 375 (통과 368, 예상된 실패 7) | 6.7 / 5.8 / 5.8초, 중앙값 5.8초 | | |
| Integration 플랜 | 99 | 4.4 / 4.4 / 4.3초, 중앙값 4.4초 | | |
| UI 전체 (`-only-testing:DanogotchiUITests`) | 43 (통과 42, 건너뜀 1) | 282.1초 | | |

- `build-for-testing` 한 번 뒤 `test-without-building`으로 실행했다.
- 시간: `xcrun xcresulttool get test-results summary`의 `finishTime - startTime`
- UI 전체는 테스트 플랜 설정대로 시뮬레이터 클론에 나눠 돌았고, `-retry-tests-on-failure -test-iterations 2`를 붙였다. 건너뜀 1개는 `LiveSmokeUITests`다.
- 파일 수: `DanogotchiTests` 97개 9,467줄, `DanogotchiUITests` 12개 1,290줄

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
