# Swift Testing 마이그레이션 전후 비교

`DanogotchiTests`를 XCTest에서 Swift Testing으로 옮기며 전후를 비교한 자료다. 기능 문서는 `docs/intents/005-swift-testing-migration/`에 있다.

## 측정 조건

- 로컬: Xcode 27.2, iPhone 17 시뮬레이터(iOS 27.2), `Danogotchi-dev` 스킴
- `build-for-testing` 한 번 뒤 `test-without-building`으로 실행한다. 병렬은 테스트 플랜 설정(`parallelizable: true`)을 따른다.
- 시간: `xcrun xcresulttool get test-results summary`의 `finishTime - startTime`
- 테스트 수: 같은 출력의 `totalTestCount`

## 실행 시간 (로컬)

| 플랜 | 전 (3회) | 전 중앙값 | 후 (3회) | 후 중앙값 |
|---|---|---|---|---|
| Unit | 37.0 / 32.2 / 38.5초 | 37.0초 | (9단계) | |
| Integration | 29.9 / 30.6 / 30.9초 | 30.6초 | (9단계) | |

CI 시간은 `docs/ci-speed.md`에 남긴다. 전: 2026-12-10 기준 Unit 1분 23초~2분 6초, Integration 56초~1분 3초

## 테스트 수

| 실행 | 전 | 후 |
|---|---|---|
| Unit 플랜 | 372 (통과 366, 건너뜀 3, 예상된 실패 3) | (6단계) |
| Integration 플랜 | 99 (suite 15개) | (6단계) |
| All (`-only-testing:DanogotchiTests`) | 474 = Unit + Integration + 측정 테스트 3 | (6단계) |

- 건너뜀 3개: Live 테스트(`LIVE_TESTS`가 없어서 `XCTSkipUnless`로 건너뜀)
- 예상된 실패 3개: `PhotoThemeFeatureTests`에서 TCA `TestStore.skipInFlightEffects()`가 남기는 "Skipped assertions" 보고
- Integration suite 15개: `ApiClientTests`, `CoreDataPreparerTests`, `DatabaseSeederTests`, `DefaultInstallationIDRepositoryTests`, `DefaultSearchThemeRepositoryTests`, `DefaultUserSettingsRepositoryTests`, `DefaultVocabBookRepositoryTests`, `DefaultWeatherRepositoryTests`, `PersistenceFailureTests`, `PetPersistenceTests`, `RemoteImageLoaderTests`, `SQLitePersistenceTests`, `StudyStatsMigrationTests`, `StudyStatsPersistenceTests`, `ThemeImagePersistenceTests`

## 코드 규모

| | 전 | 후 |
|---|---|---|
| Swift 파일 | 94 | (9단계) |
| 줄 수 | 9,274 | (9단계) |
| XCTest 단언(`XCTAssert*`·`XCTUnwrap`·`XCTFail`) | 1,700 | (9단계) |
| Swift Testing 단언(`#expect`·`#require`·`Issue.record`) | 0 | (9단계) |

- 줄 수: `find DanogotchiTests -name '*.swift' -print0 | xargs -0 cat | wc -l`
- 전 XCTest 단언 내역: `XCTAssertEqual` 1,076, `XCTAssertTrue` 174, `XCTUnwrap` 167, `XCTFail` 79, `XCTAssertFalse` 76, `XCTAssertNil` 53, `XCTAssertThrowsError` 36, `XCTAssertNotNil` 17, 기타 22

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

- 결론: `-parallel-testing-worker-count 1`과 함께 병렬을 켜면 CI 러너에서 멈췄던 시뮬레이터 클론 없이 Swift Testing 병렬을 쓸 수 있다.

## 자동 변환

- 명령: `swiftformat DanogotchiTests --enable preferSwiftTesting` (SwiftFormat 0.64.8)
- 결과: 94개 파일 중 64개를 변환했다. 변환하지 못한 파일은 근사 비교(`accuracy:`), `expectation`, 오류 검사 클로저, `setUp`·`tearDown`, `measure`, `XCTSkip`을 쓰는 테스트와 공용 도우미다.
- 자동 변환 뒤 손으로 고친 것(64개 파일 안)
  - 빌드 오류 26곳: 매크로 안 throw 호출 5, `#require` 중첩 3, 키 패스 인자 4, `return Issue.record` 12, `AnyHashable` 비교 2. 그리고 `CoreGraphics` import 1곳
  - SwiftLint 경고 10곳: `#expect(x == [])`·`== ""` → `.isEmpty`
  - 한글 이름 테스트 10개: 영어 함수 이름 + 한글 표시 이름
  - 실행 스레드: suite 5개에 `@MainActor`, `QuizCoordinatorTests`의 RunLoop 대기를 비동기 대기로
  - 같은 host를 쓰는 suite 2개에 `.serialized`

## 변환 패턴 표

(5단계)

## 매개변수 테스트로 합칠 후보

(5단계)
