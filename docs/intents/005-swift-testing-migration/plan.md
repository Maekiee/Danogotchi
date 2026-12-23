# Plan: 단위 테스트를 Swift Testing으로 옮기기 (from intent.md 2026-12-11)
Source: ./spec.md
Status: approved

## 바뀌는 파일 (Files that change)

경로는 저장소 루트 기준이고, 괄호 안 숫자는 작업 순서의 단계다.

- `docs/records/swift-testing-migration.md` (new, 1·2·9)
- `.swiftformat` (modified, 3)
- `DanogotchiTests/` 자동 변환 파일 64개 (modified, 3). 목록은 3단계 명령의 결과로 정해진다.
- `DanogotchiTests/ImageTestSupport.swift`, `PhotoThemeTestSupport.swift`, `NetworkTestSupport.swift`, `RemoteVocabBookTestSupport.swift` (modified, 4)
- `DanogotchiTests/` 수동 변환 테스트 21개 (modified, 5)
  - 근사 비교(`accuracy:`): `WeatherSpriteTests`, `PetSpriteTests`, `PhotoCropScrollViewTests`, `VocabUseCaseTests`, `PetStateTests`, `PetTests`, `ThemeImageRendererTests`
  - 비동기 대기(`expectation`·`fulfillment`): `SearchThemeSavingTests`, `PersistenceViewModelTests`, `PetViewModelTests`, `ThemeImagePersistenceTests`, `PersistenceFailureTests`, `SearchThemeViewModelTests`, `ExploreVocabViewModelTests`
  - 오류 검사 클로저(`XCTAssertThrowsError { error in … }`): `StudyStatsMigrationTests`, `CoreDataPreparerTests`, `DatabasePreparationErrorTests`
  - `setUp`·`tearDown`: `PetPersistenceTests`
  - Live: `DefaultWeatherRepositoryLiveTests`, `DefaultSearchThemeRepositoryLiveTests`, `FirestoreVocabBookRepositoryLiveTests`
- `DanogotchiTests/Tag+Danogotchi.swift` (new, 6)
- `DanogotchiTests/` Integration 15개 suite 파일 (modified, 6)
- `Unit.xctestplan`, `Integration.xctestplan` (modified, 6)
- `.github/workflows/ci-develop-pr.yml`, `ci-main-pr.yml`, `ci-main-push.yml` (modified, 7)
- `CLAUDE.md`, `docs/rules/test-types.md` (modified, 8)
- `docs/records/ci-speed.md` (modified, 10)

바뀌지 않는 것: `DanogotchiTests/ImagePipelineMeasurementTests.swift`, `DanogotchiUITests/`, `AllTests.xctestplan`, `Smoke.xctestplan`, `.claude/skills/verify/SKILL.md`, 앱 코드(`Danogotchi/`)

## 작업 순서 (Order of work)

순서대로 구현하고, 단계마다 아래 규칙을 지킨다.

- 구현을 시작하기 전에 intent·spec·plan을 커밋한다. 커밋 메시지는 `docs: Swift Testing 마이그레이션 intent, spec, plan 작성`이다.
- 확인이 통과하면 체크박스를 표시하고 커밋 하나로 남긴다. 2단계는 시험 코드를 커밋하지 않는다.
- 확인이 실패하면 고친다. 두 번 시도해도 안 되면 멈추고 알린다.
- 멈춰서 사용자에게 확인받는 곳은 세 군데다.
  - 2단계가 끝났을 때 결과 보고
  - 6단계에서 테스트 플랜 태그를 설정할 때(사용자 작업)
  - 10단계에서 push하기 전
- 계획과 다르게 구현해야 하면 "계획 변경 기록"에 이유를 적고 같은 커밋에 넣는다.

### 공통 명령

```sh
X="-project Danogotchi.xcodeproj -scheme Danogotchi-dev -skipMacroValidation -skipPackagePluginValidation"
D='platform=iOS Simulator,name=iPhone 17'
R=<scratchpad>/results   # 단계마다 비우고 쓴다
xcodebuild $X build-for-testing -destination "$D"
xcodebuild $X test-without-building -destination "$D" -testPlan Unit -resultBundlePath $R/Unit-1.xcresult
xcodebuild $X test-without-building -destination "$D" -testPlan Integration -resultBundlePath $R/Integration-1.xcresult
xcodebuild $X test-without-building -destination "$D" -only-testing:DanogotchiTests -resultBundlePath $R/All.xcresult
```

- 테스트 수: `xcrun xcresulttool get test-results summary --path <xcresult>`의 `totalTestCount`
- 실행 시간: 같은 출력의 `finishTime - startTime`(초)
- suite 목록: `xcrun xcresulttool get test-results tests --path <xcresult>`
- 병렬 옵션을 따로 주지 않으면 플랜 설정(`parallelizable: true`)대로 돈다. 로컬 전후 비교는 이 기본값으로 한다.

---

- [x] **1. 마이그레이션 전 기준을 잰다** (A1~A3·A10, R10)
  - 코드를 바꾸지 않고 공통 명령을 실행한다. Unit과 Integration은 각각 3번 실행하고(`-1`~`-3`), All은 1번 실행한다.
  - `docs/records/swift-testing-migration.md`를 새로 만들고 "전" 값을 적는다.
    - 실행 시간: Unit·Integration 각 3회 값과 중앙값. 기기는 iPhone 17, Xcode 27.2
    - 테스트 수: Unit, Integration, All의 `totalTestCount`. Live 3개가 Unit 수에 들어 있는지(건너뜀으로 집계되는지)도 적는다.
    - Integration suite 목록(15개)
    - 코드 규모
      - 줄 수: `find DanogotchiTests -name '*.swift' -print0 | xargs -0 cat | wc -l`
      - XCTest 단언 수: `grep -rhoE 'XCTAssert\w*|XCTUnwrap|XCTFail' DanogotchiTests | wc -l`
    - CI 기준: `docs/records/ci-speed.md`의 2026-12-10 값(Unit 1분 23초~2분 6초, Integration 56초~1분 3초)을 링크로 남긴다.
  - 확인: 모든 실행이 통과하고, 문서에 위 값이 모두 있다.
  - 커밋: `docs: Swift Testing 마이그레이션 전 기준 기록`

- [x] **2. CI 옵션이 Swift Testing에 적용되는지 시험한다** (R7, spec 우려사항) — 커밋하지 않는 시험
  - 임시 파일 `DanogotchiTests/SpikeTests.swift`를 만든다.

    ```swift
    import Testing

    struct SpikeParallelTests {
        @Test func first() async throws { try await Task.sleep(for: .seconds(5)) }
        @Test func second() async throws { try await Task.sleep(for: .seconds(5)) }
    }

    struct SpikeTimeoutTests {
        @Test func sleepsPastAllowance() async throws { try await Task.sleep(for: .seconds(90)) }
    }
    ```

  - `build-for-testing` 뒤에 아래를 실행한다. 출력은 `tee`로 `$R/<이름>.log`에 남긴다.

    | 이름 | 옵션 | 알아낼 것 |
    |---|---|---|
    | par-yes | `-only-testing:DanogotchiTests/SpikeParallelTests -parallel-testing-enabled YES` | 시간이 약 5초면 병렬로 돈 것이다. 로그에 `Clone`이 있으면 클론이 생긴 것이다 |
    | par-no | `-only-testing:DanogotchiTests/SpikeParallelTests` + CI `TEST_OPTIONS` 그대로 | 시간이 약 10초면 `-parallel-testing-enabled NO`가 Swift Testing 병렬도 끈다는 뜻이다 |
    | mixed-yes | `-only-testing:DanogotchiTests/SpikeParallelTests -only-testing:DanogotchiTests/PetTests -parallel-testing-enabled YES` | XCTest 클래스가 섞이면 클론이 생기는지 확인한다(`PetTests`는 아직 XCTest) |
    | timeout | `-only-testing:DanogotchiTests/SpikeTimeoutTests` + CI `TEST_OPTIONS` 그대로 | 약 60초에 실패하면 시간 제한이 적용되는 것이고, 90초 뒤 통과하면 적용되지 않는 것이다 |
    | one-paren | `-only-testing:'DanogotchiTests/SpikeParallelTests/first()'` | 테스트 1개만 도는지 확인한다 |
    | one-bare | `-only-testing:DanogotchiTests/SpikeParallelTests/first` | 테스트 1개만 도는지 확인한다 |

    - 시간은 각 xcresult의 `finishTime - startTime`으로 잰다. 앱 실행 시간이 함께 들어가므로 par-yes와 par-no의 차이로 판단한다.
  - `SpikeTests.swift`를 지우고 `git status`가 깨끗한지 확인한다.
  - `docs/records/swift-testing-migration.md`에 "CI 옵션 시험" 절을 만들어 표의 결과를 적는다.
  - spec R7에 따라 7단계를 정한다.
    - par-yes에 클론이 없고 병렬로 돌았다 → 7단계 기본안
    - 클론이 생겼다 → 7단계 대안
    - timeout이 적용되지 않았다 → 8단계에서 `test-types.md`에 적는다
  - **멈춤:** 결과와 7단계 선택을 사용자에게 보고하고 확인받는다.
  - 커밋: `docs: Swift Testing CI 옵션 시험 결과 기록`

- [x] **3. 이름 옵션을 넣고 SwiftFormat으로 자동 변환한다** (R1·R3·R6)
  - `.swiftformat`의 `--max-width 140` 아래에 넣는다.

    ```
    # Swift Testing 테스트 이름은 test_ 없는 camelCase (기본값은 띄어쓰기 이름)
    --test-case-name-format standard-identifiers
    ```

  - 저장소 루트에서 `swiftformat DanogotchiTests --enable preferSwiftTesting`을 실행한다. `preferSwiftTesting`은 이 명령에서만 켜고 `.swiftformat`에는 넣지 않는다.
    - 출력이 `64/94 files formatted`가 아니면 멈추고 차이를 확인한다.
  - 같은 host에 가짜 응답을 등록하는 두 suite에 `@Suite(.serialized)`를 붙인다: `DefaultSearchThemeRepositoryTests`, `DefaultWeatherRepositoryTests`
  - 확인
    - `build-for-testing`이 통과한다. SwiftLint 오류도 없어야 한다.
    - `swiftformat --lint DanogotchiTests`가 통과한다.
    - `` grep -rnE '@Test func (test|`)' DanogotchiTests ``의 결과가 없다. 즉 `test` 접두어나 띄어쓰기 이름이 남지 않았다.
    - All 실행이 통과하고 `totalTestCount`가 1단계 All과 같다.
    - Unit·Integration 플랜 실행이 통과한다. 이 단계에서는 플랜의 클래스 이름 목록이 Swift Testing suite에도 적용되는지 모르므로, 수가 1단계와 다르면 기록만 한다.
    - 병렬에서만 실패하는 테스트가 있으면(`-parallel-testing-enabled NO`로는 통과) 원인을 기록하고 멈춰서 알린다.
  - `docs/records/swift-testing-migration.md`의 "자동 변환" 절에 자동으로 변환된 파일 수(64/94)를 적는다.
  - 커밋: `refactor: SwiftFormat으로 테스트 64개 파일을 Swift Testing으로 자동 변환`

- [x] **4. 공용 도우미 4개를 Swift Testing으로 바꾼다** (R1)
  - 공통 규칙
    - `file: StaticString = #filePath, line: UInt = #line` → `sourceLocation: SourceLocation = #_sourceLocation`
    - 안에서 넘기는 `file: file, line: line` → `sourceLocation: sourceLocation`
    - `import XCTest` → `import Testing`
  - `ImageTestSupport.swift`
    - `XCTUnwrap(x, file:line:)` → `#require(x, sourceLocation:)`
    - `XCTAssertEqual(a, b, accuracy: 20, …)` → `#expect(abs(a - b) <= 20, sourceLocation:)`
    - `XCTAssertEqual(a, b, …)` → `#expect(a == b, sourceLocation:)`
  - `PhotoThemeTestSupport.swift`: `XCTAssertNil`·`XCTFail`·`XCTUnwrap`를 `#expect(… == nil)`·`Issue.record`·`#require`로 바꾼다.
  - `RemoteVocabBookTestSupport.swift`: `waitUntil`의 `XCTFail`을 `Issue.record("조건을 기다리다 시간 초과", sourceLocation:)`로 바꾼다.
  - `NetworkTestSupport.swift`
    - `makeStubbedApiClient`의 `XCTUnwrap`은 `#require`로 바꾼다.
    - `StubURLProtocol.startLoading()`은 테스트 밖에서 도는 코드라 `#require`를 쓰지 않는다. `guard let … else { throw URLError(.badURL) }`로 바꾸고, 지금처럼 `catch`에서 `didFailWithError`로 넘긴다.
  - 확인
    - `build-for-testing`이 통과한다.
    - All 실행이 통과하고 `totalTestCount`가 1단계 All과 같다.
    - 도우미의 실패가 Swift Testing 테스트 실패로 보고되는지 본다. 자동 변환된 `LibraryViewModelTests`의 `waitUntil` 호출 하나를 임시로 `waitUntil(timeout: 0.1) { false }`로 바꾸고, 그 테스트만 실행해 실패하는지 확인한 뒤 되돌린다.
  - 이 단계와 5단계 사이에는 아직 XCTest인 테스트가 Swift Testing 도우미를 부른다. 그래서 중간 상태의 판단은 "통과"까지만 하고, 실패 보고의 정확성은 5단계 뒤에 본다.
  - 커밋: `refactor: 테스트 공용 도우미를 Swift Testing 단언으로 변경`

- [x] **5. 남은 테스트 21개를 손으로 옮긴다** (R1·R2·R4의 Live)
  - 자동 변환된 파일과 같은 모양으로 쓴다.
    - `final class X` suite, `@MainActor`는 유지한다.
    - `@Test func 이름()`, 단언은 `#expect`·`#require`·`Issue.record`를 쓴다.
  - 패턴별 대응
    - 근사 비교: `XCTAssertEqual(a, b, accuracy: e)` → `#expect(abs(a - b) <= e)`
    - 오류 검사 클로저: `XCTAssertThrowsError(try f()) { error in … }` → `let error = #expect(throws: (any Error).self) { try f() }` 다음에 `error`로 같은 검사를 한다.
    - 비동기 대기
      - 이벤트가 본문 안에서 끝나면 `await confirmation { confirm in … }`
      - 본문이 끝난 뒤 콜백이 오면 `withCheckedContinuation`으로 기다린다.
      - 파일마다 고른 방법을 패턴 표에 적는다. 기다리던 조건과 시간 제한의 의미는 바꾸지 않는다.
    - `setUp()`·`tearDown()` → `init()`·`deinit`
    - Live 3개: `setUpWithError`의 `XCTSkipUnless`를 지우고 suite에 아래를 붙인다. 태그는 6단계에서 더한다.

      ```swift
      @Suite(.enabled(if: ProcessInfo.processInfo.environment["LIVE_TESTS"] == "1", "LIVE_TESTS=1일 때만 실제 서버를 호출한다"))
      ```

  - 패턴 묶음별로 커밋을 나눠도 된다. 묶음마다 `build-for-testing`과 해당 파일 테스트가 통과해야 한다.
  - 확인
    - `grep -rl 'import XCTest' DanogotchiTests`의 결과가 `DanogotchiTests/ImagePipelineMeasurementTests.swift` 하나다(A3).
    - All 실행이 통과하고 `totalTestCount`가 1단계 All과 같다. Live 3개는 건너뜀으로 집계된다(A6).
    - 4단계의 도우미 실패 확인을 한 번 더 한다. 이번에는 이 단계에서 옮긴 `PersistenceViewModelTests`의 `waitUntil`로 한다.
  - `docs/records/swift-testing-migration.md`
    - "변환 패턴 표"에 XCTest → Swift Testing 대응과 손으로 고친 이유를 적는다.
    - "자동 변환" 절에 수동 변환 파일 수와 이유(위 패턴 묶음)를 적는다.
    - 매개변수 테스트로 합칠 후보를 적는다(R2).
  - 커밋: `refactor: 남은 XCTest 테스트를 Swift Testing으로 변환` (묶음별로 나누면 뒤에 묶음 이름을 붙인다)

- [x] **6. 태그를 붙이고 테스트 플랜을 태그로 거르게 바꾼다** (R4·R5, A1·A2·A4·A5)
  - `DanogotchiTests/Tag+Danogotchi.swift`

    ```swift
    import Testing

    /// 테스트 플랜이 거르는 테스트 종류 — docs/rules/test-types.md
    extension Tag {
        @Tag static var integration: Self
        @Tag static var live: Self
    }
    ```

  - Integration 15개 suite(`test-types.md`·spec 003 R6의 목록)에 `@Suite(.tags(.integration))`를 붙인다. 3단계에서 `.serialized`를 붙인 두 suite는 `@Suite(.serialized, .tags(.integration))`로 쓴다.
  - Live 3개 suite의 `@Suite`에 `.tags(.live)`를 더한다.
  - 테스트 플랜의 태그 JSON 형식은 문서에서 찾지 못했다. Xcode 27.2 `IDEFoundation`에서 확인한 키는 `selectedTags`·`skippedTags`이고, 태그 선택에 `includeXCTests` 값이 있다.
  - **멈춤(사용자 작업):** Xcode 테스트 플랜 편집기의 Tests 탭에서 아래처럼 설정하고 저장해 달라고 요청한다. 약 1분 걸린다.
    - `Unit.xctestplan`: Exclude Tags에 `integration`, `live`
    - `Integration.xctestplan`: Include Tags에 `integration`
  - 저장된 JSON을 확인한 뒤 나머지를 손으로 고친다.
    - `Unit.xctestplan`: `skippedTests`에서 Integration 15개를 지우고 `ImagePipelineMeasurementTests`만 남긴다.
    - `Integration.xctestplan`: `selectedTests`를 지운다.
  - 확인
    - A1: Unit의 `totalTestCount` = 1단계 Unit − Live 수. 1단계에서 Live가 Unit에 집계되지 않았다면 1단계 Unit과 같다.
    - A2: Integration의 `totalTestCount` = 1단계 Integration이다. suite 목록은 1단계 목록과 정확히 같아야 하고, `ImagePipelineMeasurementTests`가 없어야 한다. 있으면 `includeXCTests`를 끄고 기록한다.
    - A3: All의 `totalTestCount` = 1단계 All
    - A4: 임시 suite 하나에 `.tags(.integration)`을 붙이고 플랜은 고치지 않는다. Integration 수는 +1, Unit 수는 그대로인지 보고 되돌린다.
    - A5: 같은 임시 suite에 `.tags(.integraton)`을 붙여 빌드가 실패하는지 보고 되돌린다.
  - 커밋: `test: Integration·Live에 태그를 붙이고 테스트 플랜을 태그로 거르기`

- [x] **7. CI의 Unit·Integration 병렬 옵션을 바꾼다** (R6·R7, A9) — 2단계 결과로 고른 안
  - 기본안(클론 없음): 세 워크플로의 `TEST_OPTIONS`와 그 위 주석을 바꾼다. `UI_TEST_OPTIONS`는 그대로 둔다.

    ```yaml
    # Swift Testing은 한 프로세스 안에서 병렬로 돈다(시뮬레이터 클론 없음), 멈춘 테스트는 1분 뒤 실패
    TEST_OPTIONS: -test-timeouts-enabled YES -default-test-execution-time-allowance 60
    ```

    - 2단계에서 시간 제한이 적용되지 않았다면 주석의 "멈춘 테스트는 1분 뒤 실패"를 빼고, 옵션은 XCTest(측정 테스트)를 위해 남긴다.
  - 대안(클론이 생김): 워크플로는 바꾸지 않는다. 이유는 "계획 변경 기록"에 적는다.
  - 확인
    - `actionlint`가 통과한다(003과 같은 방법).
    - 로컬에서 CI와 같은 옵션으로 Unit·Integration을 실행해 통과하는지 본다. `-quiet`는 빼도 된다.
  - 커밋: `ci: Unit·Integration 단계 병렬 실행 켜기` (대안이면 이 단계는 커밋 없이 기록만 한다)

- [x] **8. 문서와 명령을 갱신한다** (R9)
  - `CLAUDE.md`의 "단위 테스트 하나" 줄: 2단계에서 확인한 형식으로 바꾼다. 예: 메서드 하나는 `/이름()`
  - `docs/rules/test-types.md`
    - 종류 표 Unit 실행 칸: "(Integration 클래스 제외)" → "(`integration`·`live` 태그 제외)"
    - 종류 표 Integration 실행 칸: "(Integration 클래스만)" → "(`integration` 태그만)"
    - 규칙
      - "Integration 클래스를 추가하면 `Unit.xctestplan`의 `skippedTests`와…" 문장과 "Swift Testing으로 마이그레이션한 뒤에는…" 문장을 하나로 바꾼다: "Integration suite에는 `.tags(.integration)`을 붙인다. 테스트 플랜은 태그로 거르므로 고치지 않는다."
      - Live 문장: "`LIVE_TESTS=1`일 때만 실행되게 한다" → "`.tags(.live)`와 `.enabled(if: LIVE_TESTS == "1")`을 붙인다"
      - 2단계에서 시간 제한이 적용되지 않았다면 그 사실을 적는다.
  - 확인
    - `grep -n "skippedTests\|클래스 제외\|클래스만" docs/rules/test-types.md`에 옛 규칙이 남지 않는다.
    - `CLAUDE.md`의 새 명령으로 테스트 하나를 실행해 1개만 돈다(A8).
  - 커밋: `docs: Swift Testing 태그 기준으로 테스트 문서와 명령 갱신`

- [x] **9. 마이그레이션 뒤를 재고 비교 자료를 마무리한다** (A10, R10, 성공 기준)
  - 공통 명령으로 Unit·Integration을 각각 5번 연속 실행한다. 모두 통과해야 한다(병렬 흔들림 확인).
    - 그중 마지막 3번으로 중앙값을 낸다.
    - 실패가 있으면 spec R6대로 원인을 기록한다. Core Data 같은 공유 상태가 원인이면 그 플랜의 `parallelizable`만 끄고 다시 5번 실행한다.
  - `docs/records/swift-testing-migration.md`에 "후" 값을 적는다.
    - 실행 시간: 3회 값과 중앙값, 전후 비교
    - 테스트 수
    - 코드 규모: 줄 수, Swift Testing 단언 수(`grep -rhoE '#expect|#require|Issue\.record' DanogotchiTests | wc -l`)와 남은 XCTest 단언 수
  - 확인: A10에 따라 Unit·Integration 각각 "후" 중앙값이 "전" 중앙값보다 길지 않다. 길면 멈추고 알린다.
  - 커밋: `docs: Swift Testing 마이그레이션 후 측정과 비교 자료 정리`

- [x] **10. PR을 열고 CI 시간을 기록한다** (A9, R11)
  - `/code-review` → `/simplify` → `/verify pr` 순서로 실행한다. 고친 것은 커밋한다.
  - **멈춤:** 사용자에게 push와 PR 생성을 확인받는다. `/ship`은 사용자가 입력한다.
    - PR은 `develop/v2.5.0`으로 보낸다. 본문은 문제, 결과 동작, 검증 순서로 쓴다.
  - CI의 `format`과 `test`가 통과하면 `gh run view <run> --json jobs`로 Unit·Integration 단계 시간을 잰다.
    - `docs/records/ci-speed.md`에 "기준: Swift Testing (PR #번호)" 절로 기록하고 커밋·push한다. 문서만 바뀐 push라 테스트 job은 생략된다.
  - 그 뒤 `.claude/scripts/auto-merge.sh <PR 번호>`로 자동 머지를 건다. 기록보다 먼저 걸면 기록 전에 머지되므로 순서를 지킨다.

## 위험 (Risks)

- **2단계 결과가 계획의 전제를 바꿀 수 있다.**
  - 클론이 생기거나 `NO`가 Swift Testing 병렬을 끄지 않는다면 7단계 선택이 달라진다.
  - 그래서 변환 전에 시험하고 멈춰서 보고한다.
- **병렬 실행에서 Core Data 테스트가 흔들릴 수 있다(3·9단계).**
  - 한 번 통과해도 안심할 수 없어서 9단계에서 5번 연속 실행한다.
  - 원인이 공유 상태면 그 플랜의 병렬만 끈다. 앱 코드를 고쳐야 하면 Ask first다.
- **4~5단계 사이의 중간 상태에서는 실패 보고가 정확하지 않을 수 있다.**
  - 도우미와 테스트가 서로 다른 프레임워크의 단언을 쓰기 때문이다.
  - 중간에는 통과 여부만 보고, 5단계 뒤에 일부러 실패시켜 보고 확인한다.
- **비동기 대기를 옮기다가 확인 내용이 약해질 수 있다(5단계).**
  - `confirmation`은 본문 안에서 이벤트가 끝나야 한다. 그런데 본문 밖에서 오는 콜백을 기다리던 테스트를 그대로 옮기면, 기다리지 않고 통과할 수 있다.
  - 파일마다 방법을 패턴 표에 적어 리뷰 대상으로 남긴다.
- **테스트 플랜 태그 JSON 형식을 모른다(6단계).**
  - 손으로 추측해 쓰면 Xcode가 무시해 조용히 전부 돌 수 있다.
  - 사용자가 편집기로 한 번 저장한 형식을 쓰고, 테스트 수와 suite 목록으로 확인한다.
- **PR이 크다.** 자동 변환 커밋(3)과 손 변환 커밋(4·5)을 나눠 리뷰한다.

## 선택하지 않은 방법 (Alternatives not chosen)

- **변환 뒤에 CI 옵션 시험:** 시험 결과에 따라 7단계가 달라진다. 변환을 다 한 뒤에 전제가 틀린 것을 알면 되돌릴 일이 커진다.
- **도우미를 마지막에 바꾸기:** 자동 변환된 테스트 4개(`LibraryViewModelTests` 등)가 `XCTFail`을 쓰는 `waitUntil`을 부른다. 도우미를 먼저 바꿔야 남은 테스트를 옮기는 동안 기준이 하나로 유지된다.
- **테스트 플랜 태그 JSON을 추측해서 쓰기:** 형식이 틀리면 조용히 무시될 수 있다. 사용자 작업 1분으로 확실한 형식을 얻는다.
- **명령줄 태그 필터(`-only-testing-tags`)로 CI 거르기:** 플랜이 이미 태그로 거르므로 CI 명령은 바꿀 필요가 없다.
- **`ci-speed.md` 기록을 다른 PR로:** 같은 PR에서 CI가 통과한 뒤 문서만 더하면 테스트 job이 생략되어 추가 비용이 없다.

## 증명 (Proof)

- 1단계: 전 기준값(시간·수·suite·코드 규모)이 문서에 있다.
- 2단계: 시험 6개의 결과가 문서에 있고, 사용자가 7단계 안을 확인했다.
- 3·5단계: All의 `totalTestCount`가 1단계와 같고, `import XCTest`는 측정 테스트 하나에만 남는다.
- 4·5단계: 도우미 실패가 Swift Testing 테스트 실패로 보고된다.
- 6단계: A1~A5
- 8단계: A8
- 9단계: 5번 연속 통과, A10(중앙값 비교)
- 10단계: PR의 `format`·`test` 통과(A9)와 `ci-speed.md` 기록

## 계획 변경 기록 (Deviations)

- 2026-12-11, 구현 전 범위 점검: 비동기 대기는 `XCTestExpectation`을 대신할 도우미 하나로 옮긴다(사용자 결정). 5단계의 `confirmation`·`withCheckedContinuation` 방식을 대신한다.
  - 이유: 7개 파일에 약 140줄이다. 그중 `isInverted` 9곳, `expectedFulfillmentCount` 2곳, `assertForOverFulfill = false` 1곳이 있고, 테스트 더블 2개(`ControlledSearchRepository`, `ThemeImagePersistenceTests`의 가짜 로더)가 기다림 객체를 들고 있다. `confirmation`은 본문 밖에서 오는 콜백을 시간 제한을 두고 기다릴 수 없어서, 곳곳을 다시 쓰면 기다리지 않고 통과하는 테스트가 생기기 쉽다.
  - 4단계에 새 파일 두 개를 더한다.
    - `DanogotchiTests/TestExpectation.swift`: `TestExpectation`(`fulfill()`, `expectedFulfillmentCount`, `isInverted`, `assertForOverFulfill`)과 `fulfillment(of:timeout:sourceLocation:)`. 못 채운 기다림, 채워진 inverted, 초과 호출을 `Issue.record`로 남긴다.
    - `DanogotchiTests/TestExpectationTests.swift`: 도우미 확인 suite. 실패해야 하는 경우는 `withKnownIssue`로 확인한다.
  - 5단계 비동기 대기 파일은 `expectation(description:)` → `TestExpectation(description:)`, `XCTestExpectation` → `TestExpectation`만 바꾼다.
  - 테스트 수: 4단계부터 All과 Unit의 `totalTestCount`는 "1단계 값 + `TestExpectationTests` 수"다.
- 2026-12-11, 1단계: 테스트 수는 474개다(xcresult `totalTestCount`). intent의 350개는 잘못 센 값이라 고쳤다.
  - Unit 372개에는 예상된 실패 3개가 있다. `PhotoThemeFeatureTests`에서 TCA `skipInFlightEffects()`가 보고하는 것이다. 수를 비교할 때 이 3개도 그대로 유지되는지 본다.
- 2026-12-11, 3단계: 테스트 이름 규칙을 바꿨다(spec R3).
  - 문제: 자동 변환이 `test_`를 떼자 한글 이름 테스트가 `학습_이력이_…()`처럼 한글로 시작하게 됐다. 그러자 SwiftLint `identifier_name`("소문자로 시작")이 error를 냈다. 한글이 들어간 테스트 이름은 모두 124개다.
  - 결정(사용자): 한글 이름 테스트는 영어 camelCase 함수 이름에 한글 표시 이름을 붙인다. 예: `@Test("학습 이력이 없으면 매일 알림 두 건만 예약한다") func schedulesOnlyTwoDailyRemindersWithoutHistory()`. 표시 이름은 옛 이름의 `_`를 공백으로 바꾼 것이다. 영어로 시작해 lint에 걸리지 않는 27개도 같은 규칙을 따른다.
  - `.swiftformat`은 `standard-identifiers` 대신 `--test-case-name-format preserve`로 둔다. `standard-identifiers`는 `@Test("…")` 표시 이름을 지운다. `preserve`는 `test_`만 떼고 이름과 표시 이름은 그대로 둔다.
  - 변환 뒤 `#expect(x == [])`·`#expect(x == "")`가 SwiftLint `empty_collection_literal`·`empty_string` 경고를 냈다. 10곳을 `.isEmpty`로 바꿨다.
- 2026-12-11, 3단계: 자동 변환 결과가 빌드나 테스트를 통과하지 못해 손으로 고쳤다. 5단계 수동 변환에도 같은 규칙을 쓴다.
  - 매크로 안에서 throw하는 호출: `try #require(f())` → `try #require(try f())` 5곳. `#require` 안에 `#require`를 넣은 중첩은 `let`으로 나눴다(3곳).
  - 키 패스 인자를 받는 최상위 호출: `#expect(!x.contains(where: \.a))` → `#expect(!x.contains { $0.a })` 3곳, `allSatisfy(\.a)` 1곳. 매크로가 키 패스를 throw하는 함수로 펼친다.
  - `return XCTFail(…)` → `Issue.record(…)` 다음 줄에 `return` (12곳). `Issue.record`는 값을 돌려준다.
  - `AnyHashable?`와 정수 비교: `== AnyHashable(0)` (2곳)
  - `import XCTest`가 대신 가져오던 `CoreGraphics`를 직접 import했다(1곳).
  - 실행 스레드: XCTest는 모든 테스트를 메인 스레드에서 돌렸고, Swift Testing은 `@MainActor`가 없는 테스트를 백그라운드에서 돌린다. 그래서 `makeInMemoryContext()`(메인 큐 `viewContext`)를 쓰는 suite 5개에 `@MainActor`를 붙였다. 붙이기 전에는 병렬 없이 돌릴 때 Core Data `save`에서 크래시가 났다.
  - `QuizCoordinatorTests`의 대기: `RunLoop.current.run`을 돌리던 동기 대기를 `Task.sleep` 비동기 대기로 바꿨다. Swift Testing은 `@MainActor` 테스트를 main queue 작업 안에서 실행하므로, RunLoop을 돌려도 UIKit이 main queue에 넣은 작업이 실행되지 않는다.
  - 확인: All 474개가 병렬 2회, 병렬 없이 1회 모두 통과했다. 클래스 이름 목록이 Swift Testing suite에는 적용되지 않아 Unit 406, Integration 65로 나뉜다(6단계에서 태그로 바로잡는다).
- 2026-12-11, 4단계: 도우미의 기본 인자 `#_sourceLocation`은 호출하는 쪽에서 펼쳐지는 매크로다. 그래서 아직 XCTest인 호출 파일 3개(`PersistenceViewModelTests`, `PhotoCropScrollViewTests`, `ThemeImageRendererTests`)에도 `import Testing`을 먼저 넣었다. 5단계에서 그대로 쓴다.
  - 확인: All 480개(474 + `TestExpectationTests` 6개)가 통과했다. `LibraryViewModelTests`의 `waitUntil`을 임시로 `{ false }`로 바꾸자 "조건을 기다리다 시간 초과" 이슈로 실패했다(되돌림).
- 2026-12-11, 5단계: 21개를 손으로 옮기지 않고 보조 스크립트 + SwiftFormat 규칙으로 옮겼다.
  - 규칙이 파일을 건너뛰는 모양만 스크립트로 먼저 바꿨다: 근사 비교, 오류 검사 클로저(`$0` 모양 포함), `expectation`, Live의 `XCTSkipUnless`. 규칙은 `fulfillment(`와 `file:line:` 매개변수가 있어도 건너뛰므로, 변환하는 동안만 숨겼다가 되돌렸다.
  - 오류 검사 클로저는 `if let error = #expect(throws: (any Error).self, performing: { … }) { … }`로 옮겼다. 계획의 `let error = …` 다음 검사와 달리, 던지지 않았을 때 뒤 검사가 실패를 한 번 더 남기지 않는다. XCTest 클로저와 같은 동작이다.
  - 변환 뒤 손으로 고친 것
    - `return Issue.record` 20곳, 매크로 안 `try` 3곳, `#require` 중첩 1곳, `== []` 6곳
    - 도우미 2개의 `sourceLocation`
    - 한글 이름 114개(3단계 규칙)
    - Live 이름의 `live_` 접두어 3개. 6단계 `.live` 태그가 대신한다.
  - 실행 스레드: suite 5개에 `@MainActor`를 붙였다. 메인 큐 Core Data 컨텍스트를 쓰는 `PetPersistenceTests`·`VocabUseCaseTests`·`PersistenceFailureTests`와 UIView를 만드는 `PetSpriteTests`·`WeatherSpriteTests`다. 테스트마다 붙어 있던 `@MainActor` 15개는 겹쳐서 지웠다.
- 2026-12-11, 5단계: 단위 테스트를 직렬로 돌린다(사용자 결정). spec R6과 7단계 기본안(병렬 켬 + 일꾼 1개)을 대신한다.
  - 문제: 480개를 병렬로 돌리면 `ThemeImagePersistenceTests` 5개가 매번 "기다리다 시간 초과"로 실패했다. 플랜 기본값(클론)과 `-parallel-testing-enabled YES -parallel-testing-worker-count 1`에서 모두 그랬다. 직렬로 돌리거나 단독으로 돌리면 통과한다.
  - 원인: 수백 개의 `@MainActor` 테스트가 한꺼번에 메인 액터에 줄을 서서, 테스트마다 약 3초를 기다렸다. 0.1~2초 기다림이 그 줄에 막혔다.
  - 시간도 병렬이 더 느렸다. Unit은 직렬 19.7초, 병렬 켬 + 일꾼 1개 23.8초다(변환 전 XCTest 중앙값 37.0초).
  - 바꾼 것: `Unit`·`Integration`·`AllTests` 플랜에서 `DanogotchiTests`의 `parallelizable`을 `false`로 했다. `AllTests`는 스킴 기본 플랜이라 `CLAUDE.md`의 `-only-testing:DanogotchiTests` 명령이 쓴다. 그래서 "바뀌지 않는 것"에서 뺐다. UI 테스트 타깃 설정은 그대로다.
  - 7단계: CI `TEST_OPTIONS`는 이미 `-parallel-testing-enabled NO`라 옵션은 그대로 둔다. 병렬을 다시 켜지 않도록 주석에 이유만 더한다.
  - 9단계: 로컬 "후" 측정은 직렬(플랜 기본값)로 한다.
  - 확인: 플랜 기본값으로 All 480개(27.6초)와 Unit 477개(16.8초)가 클론 없이 통과했다. Unit은 건너뜀 3개(Live)이고, 예상된 실패 7개는 TCA 3개와 `TestExpectationTests` 4개다. `PersistenceViewModelTests`의 `waitUntil`을 임시로 `{ false }`로 바꾸자 "조건을 기다리다 시간 초과"로 실패했다(되돌림). 6단계 전이라 Integration 플랜은 0개가 돈다(클래스 이름 목록이 suite와 맞지 않음).
- 2026-12-11, 6단계: 두 태그로 빼는 플랜은 일치 방식을 "Any Tag"로 저장해야 한다.
  - 문제: Exclude Tags에 `integration`·`live`를 넣고 저장하자 Unit이 375개가 아니라 477개를 돌렸다. 기본 일치 방식이 "All Tags"라서 두 태그를 모두 가진 테스트만 빠진다.
  - 해결(사용자 작업): 편집기의 Exclude Tags 칸 왼쪽 메뉴에서 "Any Tag"를 골라 저장했다. 플랜 JSON에는 `"skippedTags" : { "mode" : "or", "tags" : [...] }`로, xctestrun에는 `SkipTestingTags`의 `SelectionMode` `or`로 들어간다.
  - 태그 이름은 플랜과 xctestrun에 `.integration`·`.live`처럼 점을 붙여 저장된다.
  - `includeXCTests`는 바꾸지 않았다. Integration의 `selectedTags`만으로 XCTest인 `ImagePipelineMeasurementTests`가 빠졌다. Unit은 계속 `skippedTests`로 뺀다.
  - CLI로 거를 때는 `-skip-testing-tags .integration -skip-testing-tags .live`가 "Any Tag"와 같게 동작했다(378개 = 375 + 측정 3).
  - 확인: Unit 375개(372 − Live 3 + `TestExpectationTests` 6), Integration 99개(suite 15개, 1단계 목록과 같음), All 480개가 모두 통과했다. 임시 suite에 `.tags(.integration)`을 붙이자 플랜을 고치지 않아도 Integration 100개·Unit 375개였고(A4), `.integraton`으로 바꾸자 `type 'Tag' has no member 'integraton'`으로 빌드가 실패했다(A5). 임시 suite는 지웠다.
- 2026-12-11, 7단계: 5단계 결정대로 옵션은 그대로 두고, 세 워크플로의 `TEST_OPTIONS` 주석에 직렬 이유만 더했다. 커밋 이름은 `ci: 단위 테스트를 직렬로 두는 이유를 주석에 남기기`로 바꿨다.
  - 확인: actionlint가 003과 같은 `-ignore` 두 개로 통과했다. CI 옵션으로 Unit 375개·Integration 99개가 통과했다. `ci-main-pr`의 Live 단계 `-only-testing` suite 이름 3개가 Swift Testing suite를 잡는다(`LIVE_TESTS` 없이 3개 건너뜀).
- 2026-12-11, 8단계: `test-types.md` 규칙에 Exclude Tags 일치 방식("Any Tag") 문장을 더했다(6단계 문제). Live 문장은 UI 테스트 `LiveSmokeUITests`도 따르므로 옛 문장을 두고 `DanogotchiTests` Live suite의 태그·조건을 덧붙였다.
  - 확인: 옛 규칙 grep 결과가 없다. `-only-testing:'DanogotchiTests/PetTests/level1Needs2105()'`로 1개만 돌았다(A8).
- 2026-12-11, 9단계: 계획에 없던 측정을 하나 더했다. 마이그레이션 전 코드(`081a85a`)를 별도 워크트리에서 직렬(`-parallel-testing-enabled NO`)로 3번씩 쟀다.
  - 이유: "전"은 클론 병렬, "후"는 직렬이라 두 변화가 섞여 있다. Swift Testing만의 효과를 나눠 보려고 쟀다.
  - 결과: 같은 직렬 조건에서 전 Unit 15.6초·Integration 13.2초, 후 16.1초·14.1초다. 테스트 본문 시간 합은 전후가 같다(Unit 약 4초, Integration 약 2초). 줄어든 시간(Unit 37.0 → 16.1초)은 클론을 끈 효과다.
  - A10(플랜 기본값끼리 비교)은 통과한다. 같은 조건에서는 Swift Testing이 빨라지지 않았다는 점을 비교 자료에 함께 적었다.
- 2026-12-11, 10단계 `/code-review`: 지적 2개 중 1개를 고쳤다.
  - 고침: `CoreDataPreparerTests`에 `@MainActor`를 붙였다. `CoreDataStack.init`이 메인 큐 `viewContext`의 속성을 바꾸는데, 이 suite만 빠져 백그라운드에서 돌았다(5단계 `@MainActor` 규칙).
  - 고치지 않음: "stub 핸들러 안 `#expect`의 실패가 테스트에 묶이지 않는다"는 지적. `DefaultSearchThemeRepositoryTests`의 `page=2` 검사를 임시로 틀리게 바꾸자 그 테스트가 실패하고 실행도 실패했다(되돌림).
- 2026-12-11, 10단계 `/simplify`: 네 관점(재사용·단순화·효율·근본 원인) 리뷰에서 6가지를 고쳤다.
  - `QuizCoordinatorTests`: 3단계에서 만든 비공개 `waitUntil`을 지우고 공용 `waitUntil(timeout: 3)`을 쓴다.
  - `PetPersistenceTests`: XCTest식 `!` 변수와 `deinit`을 `let`과 `init`으로 바꿨다. 옵셔널을 푸는 `guard … Issue.record; return` 6곳은 `try #require(…)`로 바꿨다.
  - `TestExpectation`: 확인 간격을 10ms에서 1ms로 줄였다. Unit 테스트 본문 시간 합이 4.0~4.1초에서 3.5~3.8초로 줄었다(XCTest 3.9초).
  - `makeInMemoryContext`·`makeFailingSaveContext`에 `@MainActor`를 붙였다. suite에 `@MainActor`를 빠뜨리면 컴파일러가 막는다.
  - `Comment(rawValue: x)` 24곳을 `"\(x)"`로 바꿨다.
  - UIKit·CoreData를 import하는 파일 30개에서 변환이 더한 `import Foundation`을 지웠다.
  - 건너뜀
    - `.live` 태그 제거: spec R5의 결정이다.
    - `final class` suite를 `struct`로 바꾸기: 82개 파일이 바뀌어 1:1 변환 범위를 넘는다.
    - `do/catch` 오류 검사를 `#expect(throws:)`로 바꾸기: XCTest의 모양을 그대로 옮긴 것이다.
    - `TestExpectationTests`의 시간 제한 줄이기: 0.13초를 얻지만 느린 CI에서 흔들릴 수 있다.
    - 가짜 응답을 세션별로 나누기, CI Live 단계를 태그로 고르기: 이번 브랜치에서 바뀐 부분이 아니고, 직렬 실행에서는 효과가 없다.
    - Xcode가 바꾼 플랜의 `options` 줄바꿈: 편집기에서 저장하면 다시 생긴다.
  - 확인: 빌드 경고는 늘지 않았다(남은 테스트 경고 3개는 마이그레이션 전부터 있다). All 480개, Unit 375개가 통과했다. Unit·Integration을 5번씩 다시 재서 비교 자료의 "후" 값을 바꿨다(Unit 16.1초, Integration 14.0초).
- 2026-12-12, 10단계 PR: `/ship`이 PR #46을 `main`으로 열었다.
  - 사용자 요청으로 base를 `develop/v2.5.0`으로 바꾸고, 제목과 본문을 문제·결과 동작·검증 순서로 다시 썼다.
  - develop CI는 base 변경으로 시작되지 않는다. 그래서 돌던 main PR CI를 취소하고 PR을 닫았다가 다시 열어 develop CI를 시작했다(사용자 결정).
  - develop CI(run 48818485309)의 `format`·`test`가 통과했다. Unit 2분 9초, Integration 1분 41초를 `ci-speed.md`에 기록했다. 빌드도 전보다 길어 한 번 잰 값으로 판단하지 않는다.
- 2026-12-12, 10단계 기록: 문서만 바꾼 push에도 `test` job이 다시 돌았다. 계획의 "문서만 바뀐 push라 테스트 job은 생략된다"가 틀렸다.
  - `.github/actions/changes`는 이번 push가 아니라 PR base부터 비교한다. PR에 Swift 파일이 있으면 문서 커밋에도 `test` job 전체가 돈다.
  - 자동 머지는 그 run(48930085260)이 통과한 뒤 됐다. 두 번째 측정값이라 별도 문서 PR로 `ci-speed.md`에 더했다.
