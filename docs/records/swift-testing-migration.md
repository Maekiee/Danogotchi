# Swift Testing 마이그레이션 전후 비교

`DanogotchiTests`를 XCTest에서 Swift Testing으로 옮기며 전후를 비교한 자료다. 기능 문서는 `docs/intents/005-swift-testing-migration/`에 있다.

## 측정 조건

- 로컬: Xcode 27.2, iPhone 17 시뮬레이터(iOS 27.2), `Danogotchi-dev` 스킴
- `build-for-testing` 한 번 뒤 `test-without-building`으로 실행한다. 병렬은 테스트 플랜 설정을 따른다.
  - 전: `parallelizable: true`. XCTest 클래스를 시뮬레이터 클론에 나눠 돌린다.
  - 후: `parallelizable: false`. 한 시뮬레이터에서 차례로 돈다(아래 "병렬 실행 결과").
- 시간: `xcrun xcresulttool get test-results summary`의 `finishTime - startTime`
- 테스트 수: 같은 출력의 `totalTestCount`

## 실행 시간 (로컬)

| 플랜 | 전 (3회) | 전 중앙값 | 후 (3회) | 후 중앙값 |
|---|---|---|---|---|
| Unit | 37.0 / 32.2 / 38.5초 | 37.0초 | 14.6 / 16.7 / 16.1초 | 16.1초 (−57%) |
| Integration | 29.9 / 30.6 / 30.9초 | 30.6초 | 14.0 / 14.0 / 13.8초 | 14.0초 (−54%) |

- 후: 2026-12-11, 10단계 `/simplify` 정리 뒤. 5번 연속 모두 통과했고, 위 값은 그중 마지막 3번이다(Unit 1·2번째 15.4·15.4초, Integration 13.3·13.6초).
- 9단계(정리 전)에는 Unit 16.1초, Integration 14.1초였다. 정리에서 `TestExpectation`의 확인 간격을 10ms에서 1ms로 줄였다. 실행 시간은 측정 오차 안에서 같고, 테스트 본문 시간 합만 줄었다(아래 표).
- 줄어든 시간은 Swift Testing이 아니라 클론을 끈 효과다. 같은 직렬 조건(`-parallel-testing-enabled NO`)으로 마이그레이션 전 코드(`081a85a`)를 다시 쟀다.

| 플랜 | 전, 직렬 (3회) | 전, 직렬 중앙값 | 후 중앙값 | 테스트 본문 시간 합 (전 → 후) |
|---|---|---|---|---|
| Unit | 15.4 / 15.6 / 16.2초 | 15.6초 | 16.1초 | 3.9초 → 3.5~3.8초 (정리 전 4.0~4.1초) |
| Integration | 14.4 / 13.2 / 13.1초 | 13.2초 | 14.0초 | 1.9~2.0초 → 1.8초 |

- 테스트 본문 시간 합은 xcresult의 테스트별 `durationInSeconds`를 더한 값이다. 전후가 거의 같다.
  - 정리 전 Unit이 0.1~0.2초 길었던 것은 `TestExpectation`이 10ms마다 확인해서 기다림마다 최대 10ms가 더 걸렸기 때문이다(효율 리뷰). XCTest는 `fulfill()` 즉시 끝났다.
- 실행 시간의 나머지(약 12초)는 테스트 앱 실행 같은 고정 비용이다. 후가 0.5~0.8초 길지만 3회 범위가 겹친다.
- 후 Unit에 더해진 `TestExpectationTests` 6개는 합쳐 0.2초 안이다.

CI 시간은 `docs/records/ci-speed.md`에 남긴다. 전: 2026-12-10 기준 Unit 1분 23초~2분 6초, Integration 56초~1분 3초. 후: PR #46의 run 2번에서 Unit 2분 9초·2분 10초, Integration 1분 41초·1분 39초(빌드도 두 번 모두 전보다 길었다. CI에서만 길어진 원인은 모른다)

## 테스트 수

| 실행 | 전 | 후 |
|---|---|---|
| Unit 플랜 | 372 (통과 366, 건너뜀 3, 예상된 실패 3) | 375 (통과 368, 예상된 실패 7) = 372 − Live 3 + `TestExpectationTests` 6 |
| Integration 플랜 | 99 (suite 15개) | 99 (suite 15개, 같은 목록) |
| All (`-only-testing:DanogotchiTests`) | 474 = Unit + Integration + 측정 테스트 3 | 480 = 474 + `TestExpectationTests` 6 (건너뜀 3, 예상된 실패 7) |

- 건너뜀 3개: Live 테스트. 전에는 `LIVE_TESTS`가 없어 `XCTSkipUnless`로 건너뛰었고, 후에는 `.enabled(if:)`로 건너뛴다. 후 Unit 플랜은 `.live` 태그로 아예 빼서 건너뜀이 0이다.
- 예상된 실패 3개: `PhotoThemeFeatureTests`에서 TCA `TestStore.skipInFlightEffects()`가 남기는 "Skipped assertions" 보고
- 후에 더해진 예상된 실패 4개: `TestExpectationTests`가 `withKnownIssue`로 도우미의 실패 기록을 확인하는 테스트
- Integration suite 15개: `ApiClientTests`, `CoreDataPreparerTests`, `DatabaseSeederTests`, `DefaultInstallationIDRepositoryTests`, `DefaultSearchThemeRepositoryTests`, `DefaultUserSettingsRepositoryTests`, `DefaultVocabBookRepositoryTests`, `DefaultWeatherRepositoryTests`, `PersistenceFailureTests`, `PetPersistenceTests`, `RemoteImageLoaderTests`, `SQLitePersistenceTests`, `StudyStatsMigrationTests`, `StudyStatsPersistenceTests`, `ThemeImagePersistenceTests`

## 코드 규모

| | 전 | 후 |
|---|---|---|
| Swift 파일 | 94 | 97 (새 파일 3개) |
| 줄 수 | 9,274 | 9,467 (새 파일 3개 108줄을 빼면 9,359, +0.9%) |
| XCTest 단언(`XCTAssert*`·`XCTUnwrap`·`XCTFail`) | 1,700 | 7 (`ImagePipelineMeasurementTests`만) |
| Swift Testing 단언(`#expect`·`#require`·`Issue.record`) | 0 | 1,690 |

- 줄 수: `find DanogotchiTests -name '*.swift' -print0 | xargs -0 cat | wc -l`
- 새 파일: `TestExpectation.swift` 54줄, `TestExpectationTests.swift` 47줄, `Tag+Danogotchi.swift` 7줄
- 전 XCTest 단언 내역: `XCTAssertEqual` 1,076, `XCTAssertTrue` 174, `XCTUnwrap` 167, `XCTFail` 79, `XCTAssertFalse` 76, `XCTAssertNil` 53, `XCTAssertThrowsError` 36, `XCTAssertNotNil` 17, 기타 22
- 후 Swift Testing 단언 내역: `#expect` 1,446, `#require` 168, `Issue.record` 76
- 줄이 늘어난 주된 이유(`git diff 081a85a` 기준)
  - `import Foundation` 45줄: `import XCTest`가 대신 가져오던 것을 자동 변환이 직접 넣었다. UIKit·CoreData를 import하는 파일의 30줄은 정리에서 지웠다.
  - `return` 27줄: `return XCTFail(…)`을 `Issue.record(…)`와 `return` 두 줄로 나눴다. 옵셔널을 푸는 6곳은 정리에서 `#require`로 바꿨다.
  - `@Suite` 18줄: 태그·`.serialized`·`.enabled(if:)`

## CI 옵션 시험

2026-12-11, 2단계에서 임시 Swift Testing suite로 시험했다. 시험 코드는 커밋하지 않았다. CI `TEST_OPTIONS`는 `-parallel-testing-enabled NO -test-timeouts-enabled YES -default-test-execution-time-allowance 60`이다.

| 시험 | 옵션 | 결과 |
|---|---|---|
| 병렬 켬 | `-parallel-testing-enabled YES` | 순수 Swift Testing만 돌려도 `Clone 1 of iPhone 17`이 생긴다 |
| 병렬 끔 | CI `TEST_OPTIONS` | 5초 테스트 2개가 10.1초에 끝난다. Swift Testing 병렬도 꺼진다 |
| XCTest 섞음 + 병렬 켬 | `-parallel-testing-enabled YES` | 클론이 생긴다 |
| 일꾼 1개 + 병렬 켬 | `-parallel-testing-enabled YES -parallel-testing-worker-count 1` | 클론 없이 원래 시뮬레이터에서 돈다. 5초 테스트 4개가 suite 5.0~5.1초에 끝난다(2회). 한 프로세스 안 병렬이 켜진다 |
| 일꾼 최대 1개 + 병렬 켬 | `-parallel-testing-enabled YES -maximum-parallel-testing-workers 1` | 클론이 생긴다 |
| 시간 제한 | CI `TEST_OPTIONS`, 90초 테스트 | 60초에 실패한다("Time limit was exceeded: 60.000 seconds"). Swift Testing에도 적용된다 |
| 테스트 하나 | `-only-testing:'DanogotchiTests/Suite/first()'` | 1개만 돈다 |
| 테스트 하나(괄호 없음) | `-only-testing:DanogotchiTests/Suite/first` | 0개가 돌고 결과가 `unknown`이다. 실패로 보이지 않으므로 괄호를 꼭 붙인다 |

- 시험 suite에서는 `-parallel-testing-worker-count 1`과 함께 병렬을 켜면 클론 없이 Swift Testing 병렬이 켜졌다. 하지만 실제 테스트 480개로는 더 느리고 실패도 났다(아래).

### 병렬 실행 결과 (5단계, 테스트 480개)

| 실행 | 옵션 | 결과 |
|---|---|---|
| All | 직렬(`-parallel-testing-enabled NO`) | 통과, 27.6초 |
| All | 일꾼 1개 + 병렬 켬 | 5개 실패, 32.9초 |
| All | 플랜 기본값(`parallelizable: true`, 클론 생김) | 5개 실패, 43.8초·44.8초 |
| Unit | 직렬 | 통과, 19.7초 |
| Unit | 일꾼 1개 + 병렬 켬 | 5개 실패, 23.8초 |

- 실패한 5개는 모두 `ThemeImagePersistenceTests`에 있다. 테마 관찰 스트림을 0.1~2초 기다리는 테스트이고, 단독으로 돌리면 통과한다.
- 원인은 메인 액터 대기 줄이다.
  - 병렬 실행에서 `@MainActor` suite의 테스트는 대부분 2.6~3.2초 걸렸다. 직렬 실행에서는 대부분 0.1초 안에 끝난다.
  - `@MainActor`가 없는 suite는 병렬에서도 대부분 0.1초 안에 끝났다.
  - 수백 개 테스트가 한꺼번에 메인 액터 하나에 줄을 서서, 테스트마다 약 3초를 기다렸다. 그 줄에 막혀 0.1~2초 기다림이 시간 초과로 끝났다.
- 이 저장소의 단위 테스트는 대부분 메인 액터에서 돌아야 한다(ViewModel, `viewContext`, UIKit). 그래서 Swift Testing 병렬로 얻는 시간보다 대기 비용이 더 크다.
- 결론: 직렬로 돌린다. CI `TEST_OPTIONS`(`-parallel-testing-enabled NO`)는 그대로 두고, `Unit`·`Integration`·`AllTests` 플랜에서 `DanogotchiTests`의 `parallelizable`을 끈다.

## 자동 변환

- 명령: `swiftformat DanogotchiTests --enable preferSwiftTesting` (SwiftFormat 0.64.8)
- 결과: 94개 파일 중 64개를 변환했다. 변환하지 못한 파일은 근사 비교(`accuracy:`), `expectation`, 오류 검사 클로저, `setUp`·`tearDown`, `measure`, `XCTSkip`을 쓰는 테스트와 공용 도우미다.
- 파일 94개 처리 내역

  | 방법 | 파일 수 |
  |---|---|
  | SwiftFormat 규칙만으로 변환 (3단계) | 64 |
  | 보조 스크립트로 모양을 바꾼 뒤 같은 규칙으로 변환 (5단계) | 21 |
  | 손으로 변환한 공용 도우미 (4단계) | 4 |
  | XCTest로 남김(`measure`) | 1 |
  | XCTest를 쓰지 않던 테스트 도우미 | 4 |

- 5단계 보조 스크립트는 규칙이 파일을 건너뛰는 모양만 바꾸고, 나머지 변환은 규칙에 맡겼다.
  - 근사 비교: `XCTAssertEqual(a, b, accuracy: e)` → `XCTAssertTrue(abs(a - b) <= e)`
  - 오류 검사 클로저: `XCTAssertThrowsError(try f()) { error in … }`(`$0` 모양 포함) → `if let error = #expect(throws: (any Error).self, performing: { try f() }) { … }`
  - 비동기 대기: `expectation(description:)`·`XCTestExpectation` → `TestExpectation`. 규칙은 `fulfillment(`가 있으면 파일을 건너뛰므로, 변환하는 동안만 다른 이름으로 바꿨다가 되돌렸다.
  - Live: `setUpWithError`의 `XCTSkipUnless` → `@Suite(.enabled(if:))`
  - 도우미의 `file:line:` 매개변수: 있으면 규칙이 파일을 건너뛰므로 지우고, 변환 뒤 `sourceLocation`을 손으로 넣었다(2곳).
- 자동 변환 뒤 손으로 고친 것(64개 파일 안)
  - 빌드 오류 26곳: 매크로 안 throw 호출 5, `#require` 중첩 3, 키 패스 인자 4, `return Issue.record` 12, `AnyHashable` 비교 2. 그리고 `CoreGraphics` import 1곳
  - SwiftLint 경고 10곳: `#expect(x == [])`·`== ""` → `.isEmpty`
  - 한글 이름 테스트 10개: 영어 함수 이름 + 한글 표시 이름
  - 실행 스레드: suite 5개에 `@MainActor`, `QuizCoordinatorTests`의 RunLoop 대기를 비동기 대기로
  - 같은 host를 쓰는 suite 2개에 `.serialized`
- 5단계 변환 뒤 손으로 고친 것(21개 파일 안)
  - 빌드 오류 24곳: `return Issue.record` 20, 매크로 안 throw 호출 3, `#require` 중첩 1
  - SwiftLint 경고 6곳: `== []` → `.isEmpty`
  - 한글 이름 테스트 114개: 영어 함수 이름 + 한글 표시 이름
  - Live 테스트 3개: 이름의 `live_` 접두어를 뗌(6단계에서 `.live` 태그가 대신한다)
  - 실행 스레드: suite 5개에 `@MainActor`. 메인 큐 Core Data 컨텍스트를 쓰는 `PetPersistenceTests`·`VocabUseCaseTests`·`PersistenceFailureTests`, UIView를 만드는 `PetSpriteTests`·`WeatherSpriteTests`다. 테스트마다 붙어 있던 `@MainActor` 15개는 suite에 붙인 것과 겹쳐 지웠다.

## 변환 패턴 표

| XCTest | Swift Testing | 변환 | 손으로 고친 이유 |
|---|---|---|---|
| `final class X: XCTestCase` | `final class X` (suite 매크로 없음) | 규칙 | |
| `func test_x()` | `@Test func x()` | 규칙 | |
| `func test_한글_이름()` | `@Test("한글 이름") func englishName()` | 손 | `test_`를 떼면 한글로 시작해 SwiftLint `identifier_name` 오류 |
| `XCTAssertEqual(a, b)`·`XCTAssertTrue`·`XCTAssertNil`·`XCTAssertLessThan` 등 | `#expect(a == b)`·`#expect(x)`·`#expect(x == nil)`·`#expect(a < b)` | 규칙 | |
| `XCTAssertEqual(x, [])`·`(x, "")` | `#expect(x.isEmpty)` | 손 | SwiftLint `empty_collection_literal`·`empty_string` 경고 |
| `XCTAssertTrue(x.contains(where: \.a))` | `#expect(x.contains { $0.a })` | 손 | 매크로가 키 패스를 throw하는 함수로 펼쳐 컴파일 오류 |
| `XCTAssertEqual(a, b, accuracy: e)` | `#expect(abs(a - b) <= e)` | 스크립트 | 규칙이 변환하지 않음 |
| `try XCTUnwrap(f())` | `try #require(try f())` | 규칙 + 손 | throw하는 호출은 매크로 안에도 `try`가 필요 |
| `XCTUnwrap(A(XCTUnwrap(b)))` | `let b = try #require(b)`로 나눔 | 손 | `#require` 중첩은 재귀 확장 오류 |
| `XCTFail(msg)` | `Issue.record(msg)` | 규칙 | |
| `return XCTFail(msg)` | `Issue.record(msg)` 다음 줄 `return` | 손 | `Issue.record`는 값을 돌려줘 Void 함수에서 `return`할 수 없음 |
| `XCTAssertThrowsError(try f())` | `#expect(throws: (any Error).self) { try f() }` | 규칙 | |
| `XCTAssertThrowsError(try f()) { error in … }` | `if let error = #expect(throws: (any Error).self, performing: { try f() }) { … }` | 스크립트 | 규칙이 변환하지 않음. 던지지 않으면 `#expect`가 실패를 남기고 블록은 건너뛴다 |
| `XCTAssertNoThrow(try f())` | `#expect(throws: Never.self) { try f() }` | 규칙 | |
| `setUp()`·`tearDown()` | `init()`·`deinit` | 규칙 | |
| `setUpWithError` + `XCTSkipUnless(cond, msg)` | `@Suite(.enabled(if: cond, msg))` | 스크립트 | 규칙이 변환하지 않음 |
| `expectation(description:)`·`fulfillment(of:timeout:)` | `TestExpectation(description:)`·같은 이름의 `fulfillment` 도우미 | 스크립트 | `confirmation`은 본문 밖 콜백을 시간 제한 두고 기다릴 수 없음 |
| `file: StaticString = #filePath, line: UInt = #line` | `sourceLocation: SourceLocation = #_sourceLocation` | 손 | 규칙이 이 매개변수가 있는 파일을 건너뜀 |
| `RunLoop.current.run(until:)` 대기 | `await Task.sleep` 대기 | 손 | `@MainActor` 테스트 안에서 RunLoop을 돌려도 main queue 작업이 실행되지 않음 |
| (메인 스레드에서 돌던 테스트) | suite에 `@MainActor` | 손 | `@MainActor`가 없으면 백그라운드에서 돌아 메인 큐 Core Data·UIView가 깨짐 |
| (같은 host에 가짜 응답을 등록하는 테스트) | `@Suite(.serialized)` | 손 | suite 안 테스트가 병렬로 돌아 가짜 응답이 섞임 |
| `measure { }` | XCTest로 남김 | | Swift Testing에 측정 API가 없음 |

## 매개변수 테스트로 합칠 후보

이번에는 1:1로 옮겼다. 아래는 `@Test(arguments:)`로 바꾸면 경우마다 따로 결과가 남는 후보다. 테스트 안 `for` 반복을 기준으로 골랐다.

- 입력과 기대값의 표를 도는 테스트
  - 오류 코드: `NetworkErrorTests`·`LocationErrorTests`·`PhotoThemeErrorTests`·`StudyStatsDataErrorTests`의 `everyCaseHasFixedDomainAndCode`, `DatabasePreparationErrorTests.stageIsFixedCodeAndCauseIsUnderlyingError`
  - 이름 표: `AnalyticsEventTests.namesAndPropertiesMatchSpec`, `CalendarStyleTests.partTitleNamesEachPartOfSpeechAndFallsBackToUnknown`, `StudyStatsStyleTests`의 4개
  - 경계값: `CrashContextTests.vocabCountBucketBoundaries`, `CurrentWeatherDTOTests.weatherTypeMapsOpenWeatherIdRanges`, `PetTests.requiredExperiencePerLevelFollowsFixedTable`, `PetStateTests`의 `hpCurveWithoutCare`·`moodTransitionsWithoutCare`·`heartCountIsAlways10`
  - 분류: `CrashReportPolicyTests`의 2개, `ApiClientTests.nonSuccessHTTPResponsesAreNotDecodedAsSuccess`(상태 코드 5개)
  - 입력 묶음: `ImageDecoderTests`의 2개(heic·webp), `OnboardingPetNameViewModelTests.emptyInputShowsNoGuidanceAndLocksDone`, `PhotoThemeCropTests`의 2개, `SelectQuizVocabsTests`의 2개, `ThemeImageRendererTests.selectedCropUsesOrientedCoordinatesForAllEXIFOrientations`(EXIF 방향 8개)
  - 열거형 전체: `PetSpriteTests`의 `deadPetPlaysSleepRegardlessOfMood`·`nineMoodsFoldIntoFourClips`, `PetTypeTests`의 2개, `WeatherSpriteTests.allSevenWeathersFitInSheetGrid`
- 따로 쓴 테스트를 하나로 합칠 수 있는 묶음
  - `PetTests`의 레벨 경계 4개: `level0CannotLevelUpAt999ButCanAt1000`, `level1Needs2105`, `maxLevelIs7AndCannotRise`, `level6IsNotMaxLevelYet`
  - `PetStateTests`의 부분 하트 4개: `remainingCells321AreTwoThirdsHalfAndOneThird`, `noPartialHeartWhenNoCellsRemain`, `hpBelowOneStillLeavesOneThirdHeart`, `zeroHPRemovesAllHearts`
- 후보가 아닌 반복: 단계를 차례로 밟는 반복(`settlingOnceEqualsSettlingInSteps`, `dailyFourCaresKeepHPAfterSevenDays` 등), 준비 데이터를 넣는 반복, 픽셀을 훑는 반복
