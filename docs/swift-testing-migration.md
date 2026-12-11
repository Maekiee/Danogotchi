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

(2단계)

## 자동 변환

(3·5단계)

## 변환 패턴 표

(5단계)

## 매개변수 테스트로 합칠 후보

(5단계)
