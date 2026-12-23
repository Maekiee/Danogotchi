# Spec: 단위 테스트를 Swift Testing으로 옮기기
Source: ./intent.md
Status: approved

## 목표 (Objective)

테스트를 쓰고 돌리는 개발자와 Claude를 위한 작업이다. `DanogotchiTests`의 XCTest 테스트를 Swift Testing으로 1:1로 옮기고, Unit·Integration·Live를 클래스 이름 목록 대신 태그로 구분한다. CI의 Unit·Integration 단계는 병렬로 돌린다.

성공하면 아래 상태가 된다.

- 성능 측정 테스트 1개 클래스를 뺀 모든 테스트가 Swift Testing으로 돈다.
- 테스트 수와 각 테스트가 확인하는 내용은 그대로다.
- 새 Integration 테스트는 태그만 붙이면 되고, 테스트 플랜은 고치지 않는다.
- 실행 시간은 이전보다 길지 않다.
- 전후 비교 자료가 문서로 남는다.

## 사용자 시나리오와 인수 조건 (User stories & acceptance criteria)

- 개발자는 Unit과 Integration을 따로 돌린다.
  - 인수 조건:

    |  | Given | When | Then |
    |---|---|---|---|
    | A1 | 마이그레이션 뒤 | `test -testPlan Unit`을 실행한다 | Swift Testing 테스트만 돈다. 테스트 수 = 마이그레이션 전 Unit 수 − Live 테스트 수(3) |
    | A2 | 마이그레이션 뒤 | `test -testPlan Integration`을 실행한다 | `integration` 태그가 붙은 15개 suite만 돈다. suite 이름은 `test-types.md`의 15개 클래스 이름과 같고, 테스트 수는 마이그레이션 전과 같다 |
    | A3 | 마이그레이션 뒤 | `test -only-testing:DanogotchiTests`를 실행한다 | 테스트 수가 마이그레이션 전과 같다. XCTest로 도는 것은 `ImagePipelineMeasurementTests`뿐이다 |

- 개발자는 새 Integration 테스트를 추가한다.
  - 인수 조건:

    |  | Given | When | Then |
    |---|---|---|---|
    | A4 | 새 suite에 `.tags(.integration)`을 붙인다 | Unit·Integration 플랜을 각각 실행한다 | 테스트 플랜을 고치지 않아도 그 suite는 Integration에서만 돈다 |
    | A5 | 태그 이름을 잘못 적는다 (예: `.integraton`) | 빌드한다 | 컴파일 오류가 난다 |

- 개발자는 Live 테스트를 돌린다.
  - 인수 조건:

    |  | Given | When | Then |
    |---|---|---|---|
    | A6 | `LIVE_TESTS`가 없다 | `test -only-testing:DanogotchiTests`를 실행한다 | Live 3개는 건너뛴 것으로 보고되고 실제 API를 호출하지 않는다 |
    | A7 | `TEST_RUNNER_LIVE_TESTS=1` | `ci-main-pr.yml` `live` job과 같은 `-only-testing` 명령을 실행한다 | Live 3개 suite가 돈다. `live` job 명령은 바꾸지 않아도 된다 |

- 개발자와 Claude는 테스트 하나만 돌린다.
  - 인수 조건:

    |  | Given | When | Then |
    |---|---|---|---|
    | A8 | 마이그레이션 뒤 | `CLAUDE.md`에 적힌 형식으로 suite 하나, 테스트 함수 하나를 실행한다 | 그 suite나 그 테스트만 돈다 |

- 개발자는 develop PR을 올린다.
  - 인수 조건:

    |  | Given | When | Then |
    |---|---|---|---|
    | A9 | 이 작업의 PR | CI가 돈다 | `format`과 `test`가 통과한다. Unit·Integration 단계는 병렬을 켜고 돈다 |
    | A10 | 마이그레이션 전후 | 로컬에서 Unit·Integration 플랜을 각각 3번 실행한다 | 마이그레이션 뒤의 중앙값이 전보다 길지 않다 |

## 요구사항 (Requirements)

- R1. 변환은 SwiftFormat 0.64.8의 `preferSwiftTesting` 규칙을 `DanogotchiTests`에 한 번 실행해서 한다. 이 규칙은 `.swiftformat`에 상시로 켜지 않는다.
  - 2026-12-11 임시 복사본에서 시험한 결과, 94개 파일 중 64개가 자동 변환됐다.
  - 자동 변환되지 않은 테스트 파일 21개(측정 테스트 제외)와 공용 도우미 4개는 같은 대응 규칙(설계의 대응표)으로 손으로 옮긴다.
- R2. 1:1로 옮긴다. XCTest 테스트 메서드 하나가 `@Test` 함수 하나가 되고, 각 테스트가 확인하는 내용은 바꾸지 않는다.
  - 비슷한 테스트를 매개변수 테스트로 합치지 않는다. 합칠 후보는 비교 자료에 적어 둔다.
- R3. 이름 규칙
  - suite는 지금 클래스 이름을 그대로 쓴다.
  - 테스트 함수는 `test_` 접두어를 떼고 camelCase로 쓴다. 예: `test_dataReturnsOriginalBytes` → `dataReturnsOriginalBytes`
  - `.swiftformat`에 `--test-case-name-format standard-identifiers`를 넣는다. 이 옵션이 없으면 SwiftFormat 기본값이 띄어쓰기 이름(raw identifier)으로 바꾼다.
- R4. 태그
  - 새 파일 `DanogotchiTests/Tag+Danogotchi.swift`에 `extension Tag`로 `integration`, `live`를 선언한다.
  - Integration 15개 suite에는 `.tags(.integration)`을 붙인다.
  - Live 3개 suite에는 `.tags(.live)`를 붙인다. `XCTSkipUnless`는 `.enabled(if: LIVE_TESTS == "1")`로 바꾼다.
- R5. 테스트 플랜
  - `Unit.xctestplan`
    - `skippedTests`에서 Integration 15개 클래스를 지운다.
    - `ImagePipelineMeasurementTests`는 남긴다. XCTest라 태그를 붙일 수 없다.
    - `skippedTags`에 `integration`, `live`를 넣는다.
  - `Integration.xctestplan`: `selectedTests`를 지우고 `selectedTags`에 `integration`을 넣는다.
  - `AllTests.xctestplan`, `Smoke.xctestplan`은 바꾸지 않는다.
- R6. 병렬 실행
  - CI 세 워크플로(`ci-develop-pr.yml`, `ci-main-pr.yml`, `ci-main-push.yml`)의 `TEST_OPTIONS`에서 `-parallel-testing-enabled NO`를 뺀다. `UI_TEST_OPTIONS`는 그대로 둔다.
  - 같은 host에 가짜 응답을 등록하는 suite에는 `@Suite(.serialized)`를 붙인다.
    - `DefaultSearchThemeRepositoryTests`: 테스트 3개가 같은 Unsplash host를 쓴다.
    - `DefaultWeatherRepositoryTests`: 테스트 2개가 같은 Weather host를 쓴다.
  - 병렬로 돌릴 때 한 플랜이 흔들리면 그 플랜의 `parallelizable`만 끄고 이유를 기록한다. 판단 기준은 성공 기준의 반복 실행이다.
- R7. CI 옵션이 Swift Testing에 적용되는지 plan 1단계에서 시험한다.
  - 병렬을 켰을 때 시뮬레이터 클론이 생기면 `-parallel-testing-enabled NO`를 유지한다. 그리고 Swift Testing 병렬이 꺼지는지와 시간을 기록한다.
  - 시간 제한 60초(`-default-test-execution-time-allowance`)가 적용되지 않으면 따로 설정을 더하지 않고 job 시간 제한에 맡긴다. 이 사실은 `test-types.md`에 적는다.
- R8. `ImagePipelineMeasurementTests`는 XCTest로 남긴다. Xcode 27.2의 `Testing.framework`에는 측정 API가 없고, 애플 문서도 성능 테스트에는 XCTest를 쓰라고 안내한다.
- R9. 문서
  - `CLAUDE.md`: 테스트 하나를 실행하는 명령을 Swift Testing 식별자 형식으로 고친다.
  - `docs/rules/test-types.md`
    - 종류 표의 "Integration 클래스 제외·만"을 태그 기준으로 고친다.
    - 규칙의 클래스 목록 관리 문장과 "마이그레이션한 뒤에는" 문장을 태그 규칙으로 바꾼다.
    - Live 규칙을 `.enabled(if:)` 기준으로 고친다.
  - `docs/records/ci-speed.md`: 이 PR의 CI 단계별 시간을 기록한다.
  - 새 파일 `docs/records/swift-testing-migration.md`: 비교 자료(R10)
- R10. 비교 자료(`docs/records/swift-testing-migration.md`)에는 아래를 남긴다.
  - 실행 시간: 로컬 Unit·Integration 플랜 전후 각 3회와 중앙값. CI 시간은 `ci-speed.md` 링크로 남긴다.
  - 코드 규모: `DanogotchiTests`의 줄 수, 단언 수(XCTAssert 계열 / `#expect`·`#require`) 전후
  - 변환 패턴 표: XCTest → Swift Testing 대응과, 손으로 고친 곳의 이유
  - 자동 변환 비율: 자동·수동 파일 수와 수동으로 옮긴 이유. 매개변수 테스트로 합칠 후보 목록
- R11. 한 PR로 `develop/v2.5.0`에 보낸다. 커밋은 단계별로 나눈다(기준 측정, 자동 변환, 수동 변환, 태그·플랜, CI, 문서).

## 설계 (Design)

- **프레임워크:** Xcode 27.2에 들어 있는 Swift Testing을 쓴다. `ImagePipelineMeasurementTests`는 XCTest로 같은 타깃에 함께 둔다.
- **작업 흐름:** 기준 측정 → 자동 변환(R1) → 수동 변환 → 태그·플랜(R4·R5) → CI 옵션(R6·R7) → 문서(R9·R10)
- **대응표:** 자동 변환 결과와 같은 규칙으로 손 변환도 맞춘다.

  | XCTest | Swift Testing |
  |---|---|
  | `final class X: XCTestCase` | `final class X` (suite, `@MainActor` 유지) |
  | `func test_a()` | `@Test func a()` |
  | `setUp()` / `setUpWithError()` / `tearDown()` | `init()` / `init() throws` / `deinit` |
  | `XCTAssertEqual(a, b)` 등 | `#expect(a == b)` |
  | `XCTAssertEqual(a, b, accuracy: e)` | `#expect(abs(a - b) <= e)` (12개 파일) |
  | `XCTUnwrap(x)` | `#require(x)` |
  | `XCTFail("…")` | `Issue.record("…")` |
  | `XCTAssertThrowsError` | `#expect(throws:)` |
  | `expectation` / `fulfillment(of:)` | `confirmation` 또는 `await`로 직접 기다림 (7개 파일) |
  | `XCTSkipUnless(LIVE_TESTS)` | `@Suite(.enabled(if:))` |

- **공용 도우미:** `NetworkTestSupport`의 `StubURLProtocol.startLoading()`은 테스트 밖에서 도는 코드라 `#require`를 쓸 수 없다. 그래서 `XCTUnwrap`을 일반 오류 throw로 바꾼다. `ImageTestSupport`의 `accuracy:` 단언은 `#expect`로 바꾼다.
- **테스트 플랜 키:** `selectedTags`, `skippedTags`. 키 이름은 Xcode 27.2의 `IDEFoundation`에서 확인했다. JSON 안의 정확한 위치는 Xcode 테스트 플랜 편집기로 한 번 만들어 확인한다.
- **명령줄 태그 필터:** Xcode 27.2 `xcodebuild`는 `-only-testing-tags`와 `-skip-testing-tags`를 받는다. 이번 작업에서는 쓰지 않는다. 플랜이 태그로 거르기 때문이다.
- 디자인: 해당 없음

## 적용한 제약과 정책 (Constraints applied)

- UI 테스트 파일(`DanogotchiUITests/`)은 수정하지 않는다.
- 실제 API는 Live만, `LIVE_TESTS=1`일 때만 호출한다.
- 최소 지원은 iOS 17.0이고, Xcode는 27.2를 쓴다.
- SwiftLint는 테스트 타깃에도 error로 걸린다(`force_unwrapping` 등). CI는 PR에서 바뀐 Swift 파일을 `swiftformat --lint`로 검사한다.
- 새 파일에는 최상위 타입을 하나만 둔다. 주석은 한 줄 개조식으로 쓴다.
- 테스트 타깃과 폴더는 나누지 않는다(intent 결정).

## 경계 (Boundaries)

- ✅ Always
  - `DanogotchiTests/` 테스트 파일 변환
  - `.swiftformat` 이름 옵션 추가
  - 테스트 플랜 태그 설정과 `.serialized` 추가
  - 문서 갱신, 로컬 테스트 반복 실행
- ⚠️ Ask first
  - 앱 코드(`Danogotchi/`) 변경
  - 테스트를 지우거나, 합치거나, 확인하는 내용을 바꾸는 일
  - 이 spec과 다르게 CI 병렬을 끄는 일
  - Live 테스트를 로컬에서 실행하는 일(실제 API 호출)
- 🚫 Never
  - UI 테스트 파일 수정
  - 실패하는 테스트를 `.disabled`나 skip으로 넘기기
  - Live가 아닌 테스트에서 실제 API 호출

## 성공 기준 (Success criteria)

- 로컬, 마이그레이션 전후 같은 시뮬레이터(iPhone 17)
  - A1~A3의 테스트 수가 맞는다. 수는 `xcrun xcresulttool get test-results summary`의 `totalTestCount`로 센다.
  - Integration 결과의 suite 목록이 15개 클래스 이름과 정확히 같다.
  - `grep -l "import XCTest" DanogotchiTests`의 결과가 `ImagePipelineMeasurementTests.swift` 하나다.
  - Unit·Integration 플랜을 병렬로 각각 5번 연속 실행해 모두 통과한다.
  - A10: 각 플랜 3회 중앙값이 마이그레이션 전보다 길지 않다.
- CI: 이 PR에서 `format`과 `test`가 통과한다(A9). 단계별 시간을 `ci-speed.md`에 남긴다.
  - CI 시간은 러너마다 차이가 커서 성공 판단에는 쓰지 않는다. 기록만 남긴다.
- `docs/records/swift-testing-migration.md`에 R10의 네 가지가 있다.

## 우려사항 (Areas of concern)

- **CI 병렬을 켜면 시뮬레이터 클론이 다시 멈출 수 있다.**
  - 003에서는 CI 러너에서 클론이 멈춰서 병렬을 껐다.
  - Swift Testing은 한 프로세스 안에서 병렬로 돌아 클론이 필요 없다. 하지만 `-parallel-testing-enabled`를 켰을 때 xcodebuild가 클론을 만드는지는 확인하지 못했다.
  - plan 1단계에서 로컬 로그로 클론 생성 여부를 확인한다(R7).
- **`-parallel-testing-enabled NO`가 Swift Testing 병렬까지 끄는지 확인하지 못했다.**
  - 끈다면 CI에서 병렬을 유지할 수 없을 때 CI 속도 이득은 없다.
- **시간 제한 60초가 Swift Testing에 적용되는지 확인하지 못했다.**
  - 적용되지 않으면 멈춘 테스트가 job 시간 제한(develop PR 90분, main PR 120분)까지 간다.
- **Core Data 테스트가 병렬에서 흔들릴 수 있다.**
  - 테스트마다 `NSPersistentContainer(name:)`로 모델을 새로 읽는다. 앱 코드는 `VocabEntity(context:)`처럼 엔티티를 만든다.
  - 한 프로세스에서 모델 여러 개가 동시에 살아 있으면 엔티티 클래스가 어느 모델의 것인지 모호해질 수 있다.
  - Integration 7개 클래스뿐 아니라 Unit 쪽 9개 클래스(`AddVocabViewModelTests` 등)와 `PetTestSupport`도 Core Data를 쓴다.
  - 흔들리면 그 플랜의 병렬만 끈다(R6). 공유 모델을 쓰도록 앱 코드를 고치는 일은 Ask first다.
- **`expectation`을 1:1로 옮기기 어려울 수 있다.**
  - `confirmation`은 본문이 끝나기 전에 이벤트가 일어나야 한다.
  - 7개 파일의 비동기 콜백 대기는 확인하는 내용이 같도록 옮기고, 방법을 패턴 표에 적는다.
- **태그 플랜과 XCTest가 섞일 때의 동작을 확인하지 못했다.**
  - `selectedTags` 플랜(Integration)에서 태그 없는 XCTest 테스트(측정)가 빠지는지 모른다.
  - Unit 플랜에서 이름 skip과 태그 skip이 함께 동작하는지도 모른다.
  - plan 1단계에서 시험한다.
- **PR이 크다.** `DanogotchiTests`의 94개 파일 중 약 90개가 바뀐다. 자동 변환 커밋과 수동 변환 커밋을 나눠 리뷰 단위로 삼는다.

## 기각한 대안 (Rejected alternatives)

- **테스트 타깃 분리 (사용자 결정, 2026-12-11):** `project.pbxproj`를 고쳐야 하고, 공용 도우미를 두 타깃이 함께 써야 하며, 빌드할 테스트 번들이 늘어난다. 태그로 같은 구분을 할 수 있다.
- **테스트 폴더 분리 (사용자 결정, 2026-12-11):** 실행 구분에는 영향이 없다. 정리를 위해 파일을 옮기는 일은 이번 범위가 아니다.
- **전부 손으로 변환:** 64개 파일은 같은 규칙으로 자동 변환된다. 손으로 옮기면 실수와 형식 차이가 생긴다.
- **`preferSwiftTesting`을 `.swiftformat`에 상시로 켜기:** 포맷 hook이 파일을 저장할 때마다 변환이 돈다. 그러면 XCTest로 남길 파일까지 바뀔 위험이 있다.
- **띄어쓰기 이름(raw identifier, SwiftFormat 기본) (사용자 결정):** 명령줄에서 쓰기 불편하다. 자동 변환이 `URLs`를 `UR ls`로 끊는 오류도 있었다.
- **`test_` 접두어 유지 (사용자 결정):** 자동 변환이 접두어를 떼므로, 다시 붙이는 일이 생긴다.
- **매개변수 테스트로 합치기 (사용자 결정):** 테스트 수가 바뀌어 빠진 테스트를 숫자로 확인할 수 없다. 후보만 기록한다.
- **struct suite로 바꾸기 (`preferStructSwiftTestingSuites`):** 1:1 범위 밖이고 변경량만 늘어난다.
- **CI 병렬은 그대로 끄고 기록만 하기:** 사용자가 병렬을 켜고 비교하기로 했다.
- **여러 PR로 나누기:** 일부만 옮긴 중간 상태에서는 이름 목록과 태그가 섞인 플랜을 따로 검증해야 한다. 지금은 열린 다른 작업 브랜치가 없어 큰 PR의 충돌 걱정이 적다.

## intent의 열린 질문 처리 (Open questions)

- 90개 파일을 한 PR로 옮길 것인가? → 확정: 한 PR, 단계별 커밋(R11)
- 하나씩 그대로 옮길 것인가, 합칠 것인가? → 확정: 1:1, 합칠 후보는 기록 (사용자 결정, R2)
- 테스트 이름 형식은? → 확정: suite는 그대로, 함수는 `test_` 없는 camelCase (사용자 결정, R3)
- 상태를 함께 쓰는 테스트는 어떻게 다룰 것인가? → 확정
  - 같은 host를 쓰는 suite 2개에 `.serialized`를 붙인다.
  - UserDefaults와 임시 폴더는 테스트마다 UUID 이름을 써서 겹치지 않는다.
  - Core Data는 반복 실행에서 흔들리면 그 플랜만 병렬을 끈다(R6).
- 실행 시간을 무엇으로 비교하고, 얼마나 줄면 성공인가? → 확정: CI 병렬을 켜고, 로컬 3회 중앙값이 길어지지 않으면 성공. CI 시간은 기록만 한다 (사용자 결정, R6·A10)
- CI의 시간 제한과 병렬 끄기 옵션이 Swift Testing에도 적용되는가? → 다음으로 넘김: plan 1단계에서 시험한다. 결과에 따른 처리는 R7에 정했다.
- 측정 테스트를 XCTest로 남길 것인가? → 확정: 남긴다(R8)
- 전후 비교 자료로 무엇을 남길 것인가? → 확정: 실행 시간, 코드 규모, 변환 패턴 표, 자동 변환 비율 (사용자 결정, R10)

## 승인 (Sign-off)
2026-12-11 Maekiee
