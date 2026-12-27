# 테스트 종류

테스트 종류별 정의와 실행 시점을 정리한다. CI(`ci-develop-pr.yml`, `ci-main-pr.yml`, `ci-main-push.yml`, `release.yml`)는 실행 시점표의 CI 칸을 따른다.

스킴은 `Danogotchi-dev`와 `Danogotchi`로 나뉘지만, 공개 API라 테스트용 API가 없고 데이터는 로컬 DB에 저장한다. 그래서 두 스킴이 같은 API를 호출하고, 자동 테스트는 Live를 빼고 실제 API를 호출하지 않는다.

## 종류

| 종류 | 검증하는 것 | 외부 의존 | 위치 | 실행 |
|---|---|---|---|---|
| Unit | Entity·UseCase·Reducer 로직 | 테스트 더블 | `DomainTests`, `DataTests`, `FeatureTests`, `DanogotchiTests` | `test -testPlan Unit` (`integration`·`live` 태그 제외) |
| Integration | Repository·ApiClient·Core Data 영속화를 함께 거치는 동작 (`ApiClientTests`, `DefaultVocabBookRepositoryTests`, `SQLitePersistenceTests` 등) | 가짜 네트워크(`StubURLProtocol`)·mock 데이터·인메모리·임시 폴더 저장소 | `DataTests`, `DanogotchiTests` | `test -testPlan Integration` (`integration` 태그만) |
| UI Test | 화면 흐름 (XCUITest) | DEBUG 시드·가짜 네트워크 | `DanogotchiUITests` | Smoke `-testPlan Smoke`, 전체 `-only-testing:DanogotchiUITests` |
| 실행 확인 | 이전 iOS(26.5)에서 앱이 실행 직후 죽지 않는지 | DEBUG 첫 설치 상태·가짜 네트워크 | `.github/scripts/launch-check.sh` | `launch-check.sh <앱.app> <시뮬레이터 UDID>` |
| Live | 실제 API(Unsplash·OpenWeather·Firestore) 응답 형식 | 실제 API | `*LiveTests`, `LiveSmokeUITests` | `TEST_RUNNER_LIVE_TESTS=1`을 붙여 해당 클래스 실행 |
| 에이전틱 테스트 | 변경한 화면, 전체 흐름, 릴리스 범위의 예상 밖 버그 | 시뮬레이터 | 코드 없음 | `/verify`, MobileBuildMCP |
| 에이전틱 E2E | 핵심 흐름 끝까지 (푸시·로컬 알림 포함) | 시뮬레이터, Release 구성, 실제 API | 코드 없음 | MobileBuildMCP |
| 실기기 E2E | 사진 선택·푸시 수신·성능 | 실기기, 개발 서명 빌드 | 코드 없음 | mobile-mcp (USB 설치) |
| TestFlight 스모크 | 업로드된 빌드가 실기기에서 동작하는지 | TestFlight | 코드 없음 | 직접 확인 |

## 실행 시점

|                | 1. 커밋 전 | 2. develop PR 전 | 3. develop PR CI | 4. main PR 전 | 5. main PR CI | 6. main 병합 후     |
| -------------- | ------- | --------------- | ---------------- | ------------ | ------------- | ---------------- |
| Format·Lint    | ✓       | ✓               | ✓                |              | ✓             |                  |
| Unit           | ✓       | ✓               | ✓                |              | ✓             | ✓ (main push CI) |
| Integration    |         | ✓               | ✓                |              | ✓             |                  |
| Unit·Integration (로컬 iOS 26.5) |  | ✓ (앱 코드 변경 시) |               |              |               |                  |
| UI Test Smoke  |         |                 | ✓                |              |               |                  |
| UI Test 전체     |         |                 |                  |              | ✓ (OS·기기 조합)  |                  |
| 실행 확인 (iOS 26.5) |       |                 | ✓ (별도 job)       |              |               |                  |
| Live           |         |                 |                  |              | ✓ (별도 job)    |                  |
| 에이전틱 테스트       | 변경한 부분  | 전체 흐름 + 변경 기능   |                  | 릴리스 범위 탐색    |               |                  |
| 에이전틱 E2E       |         |                 |                  | ✓            |               |                  |
| 실기기 E2E        |         |                 |                  | ✓            |               |                  |
| Release 빌드     |         |                 |                  | ✓ (시뮬레이터)    | ✓ (서명·내보내기)  | ✓ (main push CI) |
| 태그 커밋 CI 통과 확인 |         |                 |                  |              |               | ✓ (태그 push CD)   |
| TestFlight 스모크 |         |                 |                  |              |               | ✓ (심사 제출 전)      |

## 규칙

- 새 단위 테스트와 통합 테스트는 Swift Testing으로, UI 테스트는 XCUITest로 쓴다.
- 단위 테스트와 통합 테스트는 확인하는 레이어의 폴더(`DanogotchiTests/{App,Domain,Data,Feature}`)에, 도우미는 `DanogotchiTests/Support/`에 둔다. `Core`와 `Util`의 테스트는 `Data` 폴더에, `DesignSystem`의 테스트는 `Feature` 폴더에 둔다. `App` 폴더에는 앱이 떠 있어야 하는 테스트(창, `Info.plist` 값, Firebase)와, `Feature`와 `Data`처럼 모듈 테스트 타깃 하나가 함께 쓰지 못하는 레이어를 잇는 테스트도 둔다. 폴더마다 컴파일하는 타깃이 `Project.swift`에 정해져 있다.
- Integration과 UI Test는 실제 API를 호출하지 않는다. 가짜 네트워크·mock 데이터·DEBUG 시드를 쓴다.
- 앱 코드를 바꾼 PR 전에는 로컬 iOS 26.5에서도 Unit·Integration을 돌린다. CI의 테스트는 iOS 27.2에서만 돌고, 실행 확인은 앱이 뜨는지만 봐서 iOS 26.5에서만 실패하는 테스트(#73)를 잡지 못한다.
- main PR CI의 `release-build`는 배포와 같은 코드(`fastlane verify_release`)로 서명하고 `.ipa`까지 내보낸다. 업로드하지 않으므로 App Store가 업로드 뒤에 하는 검사는 확인하지 못한다.
- 실행 확인은 main PR CI에 넣지 않는다. 출시 PR의 코드는 develop PR에서 이미 확인했고, main으로 바로 가는 핫픽스는 위의 로컬 확인으로 잡는다.
- develop PR CI는 UI Test 중 Smoke만 돌린다. 새로 추가하거나 고친 UI Test는 develop PR 전에 로컬에서 직접 실행한다.
- Integration suite에는 `.tags(.integration)`을 붙인다. 테스트 플랜은 태그로 거르므로 고치지 않는다.
- Reducer 테스트는 Client의 클로저를, UseCase 테스트는 Repository Mock을 바꾼다(`architecture-rules.md` D13). 여기까지가 Unit이다.
- `integration` 태그는 Repository·ApiClient·영속화를 확인하는 suite와, 두 계층 이상을 실제 구현으로 잇는 suite에 붙인다.
- `Unit.xctestplan`의 Exclude Tags는 일치 방식을 "Any Tag"(JSON `"mode" : "or"`)로 둔다. "All Tags"면 두 태그를 모두 가진 테스트만 빠져서 Integration·Live가 Unit에서 돈다.
- 실제 API를 호출하는 자동 테스트는 이름을 `*LiveTests`로 하고 `LIVE_TESTS=1`일 때만 실행되게 한다. `DanogotchiTests`의 Live suite에는 `.tags(.live)`와 `.enabled(if: ProcessInfo.processInfo.environment["LIVE_TESTS"] == "1")`을 붙인다.
- Live가 실패하면 API 응답이 바뀌었는지 먼저 확인하고 병합을 판단한다.
- 4단계에서 찾은 핵심 시나리오는 작업 브랜치에서 UI Test(XCUITest)로 옮겨 develop PR로 반영한다.
- SwiftLint가 XCTest로 쓴 단위·통합 테스트(`unit_test_xctest`, 성능을 재는 `ImagePipelineMeasurementTests`는 예외), UseCase·Reducer 테스트의 실제 Repository(`unit_test_real_repository`), 빠진 태그와 실행 조건(`integration_test_tag`, `live_test_gate`)을 error로 잡는다. `integration_test_tag`는 `Default*RepositoryTests`와 `ApiClientTests`만 보므로 그 밖의 suite는 직접 판단한다.
- UI 테스트의 요소 찾기는 `DanogotchiUITests/Screens/` 화면 객체에 둔다. Claude가 고칠 수 있는 범위는 `CLAUDE.md`의 "테스트"를 따른다.
