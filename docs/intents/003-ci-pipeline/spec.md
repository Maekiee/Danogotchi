# Spec: CI를 테스트 실행 시점표대로 돌리기
Source: ./intent.md
Status: approved

## 목표 (Objective)

PR을 올리고 배포하는 개발자를 위한 작업이다. CI가 `docs/rules/test-types.md` 실행 시점표의 3·5·6열과 태그 CD 칸대로 돌게 하고, 단계마다 설정 파일을 나눈다. 성공하면 단계별 워크플로 파일 하나만 읽어도 그 단계에서 무엇이 도는지 알 수 있다. 또 태그 커밋의 CI가 통과하지 않으면 TestFlight에 배포되지 않는다.

## 사용자 시나리오와 인수 조건 (User stories & acceptance criteria)

- 개발자는 `develop/vX.Y.Z`로 PR을 올린다.
  - 인수 조건:

    |  | Given | When | Then |
    |---|---|---|---|
    | A1 | Swift 파일을 바꾼 PR | PR을 올린다 | `format`과 `test` job이 돈다. `test`는 Unit, Integration, UI 전체를 차례로 돌린다 |
    | A2 | 문서만 바꾼 PR | PR을 올린다 | `format`과 `test`가 건너뛰어지고 체크는 통과로 표시된다 |
    | A3 | 포맷이 맞지 않는 Swift 파일 하나를 고친 PR | PR을 올린다 | `format`이 실패하고 그 파일을 알려 준다. PR에서 바뀌지 않은 파일은 검사하지 않는다 |

- 개발자는 develop에서 main으로 PR을 올린다.
  - 인수 조건:

    |  | Given | When | Then |
    |---|---|---|---|
    | A4 | Swift 파일을 바꾼 PR | PR을 올린다 | `format`, `test`(UI 전체를 iPhone 17e와 iPhone 18 Pro Max에서), `live`, `release-build` job이 돈다 |
    | A5 | `live`만 실패 | 병합하려 한다 | 병합할 수 있다 |
    | A6 | `format`, `test`, `release-build` 중 하나가 실패 | 병합하려 한다 | 병합할 수 없다 (ruleset 갱신 후) |

- main에 병합된다.
  - 인수 조건:

    |  | Given | When | Then |
    |---|---|---|---|
    | A7 | Swift 파일을 바꾼 병합 | main에 push된다 | `unit`과 `release-build` job이 돈다 |

- 개발자는 main 커밋에 `v*.*.*` 태그를 push한다.
  - 인수 조건:

    |  | Given | When | Then |
    |---|---|---|---|
    | A8 | 태그 커밋의 main push CI가 성공했다 | 태그를 push한다 | TestFlight 배포가 진행된다 |
    | A9 | main push CI가 실패·취소됐거나, 그 커밋에 실행 기록이 없다 | 태그를 push한다 | 배포하지 않고 이유를 보여 준다 |
    | A10 | main push CI가 아직 돌고 있다 | 태그를 push한다 | 끝날 때까지 최대 60분 기다린 뒤 A8이나 A9로 간다 |

- 개발자는 로컬에서 Unit과 Integration을 따로 돌린다.
  - 인수 조건:

    |  | Given | When | Then |
    |---|---|---|---|
    | A11 | 현재 테스트 코드 | `-testPlan Unit`, `-testPlan Integration`을 각각 실행한다 | Unit은 Integration 15개 클래스를 빼고 돌고, Integration은 15개 클래스만 돈다. 두 실행의 테스트 수를 더하면 `DanogotchiTests` 전체 수와 같다 |

## 요구사항 (Requirements)

- R1. 단계마다 워크플로 파일을 하나씩 둔다.

  | 파일 | 트리거 | 실행 시점표 |
  |---|---|---|
  | `ci-develop-pr.yml` | `develop/**`로 가는 PR | 3열 |
  | `ci-main-pr.yml` | `main`으로 가는 PR | 5열 |
  | `ci-main-push.yml` | `main` push | 6열 (main push CI) |
  | `release.yml` | `v*.*.*` 태그 push | 6열 (태그 push CD) |

  - 기존 `ci.yml`은 지운다.
- R2. 단계별로 아래 job을 돌린다.

  | 워크플로 | job | 하는 일 | main 필수 체크 |
  |---|---|---|---|
  | develop PR | `format` | 바뀐 Swift 파일 포맷 검사 | 해당 없음 |
  |  | `test` | 빌드 1회 → Unit → Integration → UI 전체 (iPhone 17) | 해당 없음 |
  | main PR | `format` | 바뀐 Swift 파일 포맷 검사 | ✓ |
  |  | `test` | 빌드 1회 → Unit → Integration → UI 전체 (iPhone 17e) → UI 전체 (iPhone 18 Pro Max) | ✓ |
  |  | `live` | Live 클래스 4개 실행 | 아님 |
  |  | `release-build` | Release 구성 빌드 | ✓ |
  | main push | `unit` | Unit 실행 | 해당 없음 |
  |  | `release-build` | Release 구성 빌드 | 해당 없음 |
  | 태그 push | `ci-check` | 태그 커밋의 main push CI 결과 확인 | 해당 없음 |
  |  | `testflight` | 기존 배포 (`ci-check` 통과 후) | 해당 없음 |

- R3. 문서만 바뀐 PR·push는 기존 규칙대로 테스트 job을 건너뛴다. 규칙은 `.md`, `docs/`, `.github/images/`만 바뀐 경우이고, 건너뛴 job은 통과로 친다.
- R4. Format 검사는 PR이 base 브랜치에서 갈라진 지점(merge-base) 이후에 바뀐 `.swift` 파일만 검사한다. 지운 파일은 빼고, 바뀐 Swift 파일이 없으면 통과다.
- R5. 테스트를 빌드하는 Xcode는 27.2다. `xcode-27` 러너에서 고른다.
- R6. `Unit.xctestplan`과 `Integration.xctestplan`을 저장소 루트에 만들고 `Danogotchi-dev` 스킴에 붙인다. 기본 플랜은 `AllTests` 그대로 둔다.
  - Integration 클래스 15개: `ApiClientTests`, `CoreDataPreparerTests`, `DatabaseSeederTests`, `DefaultInstallationIDRepositoryTests`, `DefaultSearchThemeRepositoryTests`, `DefaultUserSettingsRepositoryTests`, `DefaultVocabBookRepositoryTests`, `DefaultWeatherRepositoryTests`, `PersistenceFailureTests`, `PetPersistenceTests`, `RemoteImageLoaderTests`, `SQLitePersistenceTests`, `StudyStatsMigrationTests`, `StudyStatsPersistenceTests`, `ThemeImagePersistenceTests`
  - Unit 플랜은 위 클래스를 `skippedTests`에, Integration 플랜은 `selectedTests`에 넣는다(`test-types.md` 규칙).
- R7. 태그 push 배포는 태그 커밋에서 `ci-main-push.yml`이 성공했을 때만 진행한다. 실행 중이면 최대 60분 기다린다.
- R8. 테스트가 실패하면 xcresult를 artifact로 올린다. 실패 문구는 xcresult에만 남기 때문이다.
- R9. 기존 동작은 유지한다.
  - 같은 워크플로·브랜치에서 새 실행이 시작되면 이전 실행을 취소한다.
  - 배포는 취소하지 않고 순서대로 기다린다.
  - 태그 커밋이 main에 있는지 확인한다.
  - 실패한 배포의 dSYM을 보관한다.
- R10. `docs/rules/test-types.md` 첫 줄의 CI 파일 이름을 새 파일 이름으로 고친다.

## 설계 (Design)

### 파일 구성

- `.github/workflows/ci-develop-pr.yml`, `ci-main-pr.yml`, `ci-main-push.yml`: 단계별 워크플로. 각 파일에 `changes` job과 그 단계의 job만 둔다.
- `.github/actions/setup/action.yml` (composite): Xcode 27.2를 고르고(`maxim-lobanov/setup-xcode`) `APP_SECRETS`를 복원한다. 네 워크플로의 macOS job이 함께 쓰고, Xcode 버전은 여기 한 곳에만 둔다.
- `.github/actions/changes/action.yml` (composite): 기존 `changes` job의 판별 스크립트를 옮기고 `code`를 출력한다. 세 CI 워크플로가 함께 쓴다.
- `release.yml`: `ci-check` job(ubuntu)을 추가하고 `testflight`가 그 job을 `needs`로 기다린다. 러너는 `xcode-27`, 준비 단계는 `setup` action과 Ruby 설치다.
- `fastlane/Fastfile`: CI가 더는 쓰지 않는 `test` lane을 지운다. `release` lane은 그대로 둔다.

### 테스트 실행 (macOS job)

- 러너는 `xcode-27`(macOS 27.0.1)이고, Xcode 27.2(빌드 27B52)를 고른다.
- 테스트 job은 fastlane 없이 `xcodebuild`를 바로 부른다. 그래서 워크플로 파일에서 실행 명령이 그대로 보인다.
- 빌드는 job마다 한 번만 한다. 지금 CI 31분 중 테스트 433개 실행은 45초 이하이고, 나머지는 거의 빌드다.
  1. `build-for-testing`: `-scheme Danogotchi-dev -destination 'platform=iOS Simulator,name=iPhone 17,OS=27.2'`
  2. 이어서 `test-without-building`을 플랜·기기마다 한 번씩 돌린다.
     - Unit: `-testPlan Unit`
     - Integration: `-testPlan Integration`
     - UI 전체: `-only-testing:DanogotchiUITests -retry-tests-on-failure -test-iterations 2` (CLAUDE.md 재시도 규칙)
     - main PR은 UI를 `name=iPhone 17e`와 `name=iPhone 18 Pro Max`(둘 다 OS=27.2)에서 차례로 돌린다.
- 공통 옵션은 지금 Fastfile 설정을 옮긴 것이다.
  - `-skipMacroValidation -skipPackagePluginValidation`
  - `-parallel-testing-enabled NO`: CI 러너에서 시뮬레이터 클론이 멈추는 것을 막는다.
  - `-test-timeouts-enabled YES -default-test-execution-time-allowance 60`
- `live`: 같은 방식으로 빌드한 뒤 `TEST_RUNNER_LIVE_TESTS=1`을 붙이고 아래 4개 클래스를 `-only-testing`으로 돌린다.
  - `DefaultWeatherRepositoryLiveTests`
  - `DefaultSearchThemeRepositoryLiveTests`
  - `FirestoreVocabBookRepositoryLiveTests`
  - `LiveSmokeUITests`
  - Unit·UI 실행에서는 이 클래스들이 `LIVE_TESTS`가 없어서 스스로 건너뛴다.
- `release-build`: `xcodebuild build -scheme Danogotchi -configuration Release -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO`
  - 배포 lane과 같은 스킴과 구성을 쓰되 서명하지 않는다.
- `unit`(main push): `xcodebuild test -scheme Danogotchi-dev -testPlan Unit`, 기기는 iPhone 17.
- Lint는 따로 돌리지 않는다. SwiftLint 빌드 플러그인이 모든 빌드에서 돌고, error는 빌드를 실패시킨다.

### Format job (ubuntu)

- SwiftFormat 0.64.8 Linux 바이너리(`swiftformat_linux.zip`, GitHub 릴리스)를 내려받는다. 로컬(Homebrew)과 같은 버전이다.
- 바뀐 파일은 `git diff --name-only --diff-filter=d "$BASE"...HEAD -- '*.swift'`로 구한다. `$BASE`는 PR base SHA다.
- 그 파일만 `swiftformat --lint`로 검사한다. 저장소의 `.swiftformat` 설정을 쓴다.

### 태그 커밋 CI 확인 (`release.yml`의 `ci-check`, ubuntu)

- `gh run list --workflow ci-main-push.yml --commit "$GITHUB_SHA" --json status,conclusion`으로 실행을 찾는다. 30초마다 다시 확인한다.
  - `completed`이고 `success`면 통과다.
  - `completed`인데 다른 결과면 실패로 끝낸다.
  - 60분이 지나도 실행이 없거나 끝나지 않으면 실패로 끝낸다.
- 권한은 `actions: read`와 `contents: read`다. 토큰은 `GITHUB_TOKEN`을 쓴다.

### 동시 실행

- CI 워크플로의 `concurrency.group`은 `${{ github.workflow }}-${{ github.ref }}`이고 `cancel-in-progress: true`다.
- `release.yml`은 지금처럼 `ios-release` 그룹으로 취소 없이 기다린다.

### 디자인

해당 없음

## 적용한 제약과 정책 (Constraints applied)

- 실제 API는 `live` job만 호출한다. Unit·Integration·UI는 가짜 네트워크와 DEBUG 시드를 쓴다.
- 저장소가 공개라 Actions 로그도 공개된다. secret은 `APP_SECRETS`·ASC·match secret으로만 넘기고 로그에 출력하지 않는다.
- UI 테스트 파일은 수정하지 않는다.
- 이번 작업에서는 기존 코드에 SwiftFormat을 적용하지 않는다. 전체 적용은 아래 경계의 별도 PR에서 한다.
- 작업 브랜치는 `develop/v2.5.0`에서 만들고 `develop/v2.5.0`으로 PR을 보낸다.

## 경계 (Boundaries)

- ✅ Always
  - 워크플로·composite action·테스트 플랜·스킴의 플랜 참조·Fastfile `test` lane·`test-types.md`의 파일 이름을 고친다.
  - 로컬에서 Unit·Integration 플랜을 실행한다.
  - `actionlint`로 워크플로 문법을 검사한다.
  - `gh`로 실행 기록을 조회한다.
- ⚠️ Ask first
  - GitHub 설정을 바꾼다: main ruleset 필수 체크에 `format`·`release-build`를 추가하는 일, `develop/**` ruleset을 만드는 일.
  - 새 main PR CI를 미리 돌려 보려고 draft PR(`ci/pipeline` → `main`)을 연다.
  - 테스트 코드를 고친다. 예: Integration 분류 때문에 클래스를 옮기는 일.
  - `APP_SECRETS`를 바꾼다.
  - 저장소 전체에 SwiftFormat을 적용하는 PR을 만들고, CLAUDE.md의 `swiftformat .` 금지 규칙을 없앤다. v2.5.0 출시 전에 별도 브랜치에서 한다.
- 🚫 Never
  - `release.yml`을 확인하려고 `v*.*.*` 태그를 push한다. 바로 배포된다.
  - UI 테스트 파일을 수정한다.
  - 이 작업에서 `swiftformat .`을 실행한다.
  - PR을 머지한다.

## 성공 기준 (Success criteria)

- 로컬: `-testPlan Unit`과 `-testPlan Integration`이 통과하고, 두 실행의 테스트 수 합이 `-only-testing:DanogotchiTests` 실행의 테스트 수와 같다 (A11).
- `actionlint`가 새 워크플로 4개와 composite action에 오류를 내지 않는다.
- 이 작업의 develop PR에서 `ci-develop-pr.yml`이 돈다.
  - `format`이 통과한다. 바뀐 Swift 파일이 없으면 검사할 파일이 없어 통과한다.
  - `test`가 Unit, Integration, UI 전체 단계를 모두 통과한다 (A1).
- Format 검사 스크립트는 로컬에서 두 경우를 확인한다 (A3).
  - 포맷이 틀린 파일을 바꾼 diff에서는 실패한다.
  - 포맷이 맞는 파일만 바꾼 diff에서는 통과한다.
- `ci-check` 스크립트는 로컬에서 `gh` 조회로 세 경우를 확인한다 (A8, A9). 워크플로 이름만 기존 `ci.yml`로 바꿔 돌린다.
  - 기존 main push 실행이 성공한 SHA에서는 통과한다.
  - 실행 기록이 없는 SHA에서는 실패한다.
- 5열·6열·태그 CD는 v2.5.0 출시 PR, 병합, 태그에서 처음 실제로 돈다. 그때 A4~A10을 확인한다.

## 우려사항 (Areas of concern)

- **UI 전체 실행 시간을 모른다.** CI에서는 병렬 없이 UI 테스트 43개를 차례로 돈다. job 시간 제한은 develop PR `test` 90분, main PR `test` 120분으로 잡는다. 너무 느리면 다음 작업(CI 속도 측정·캐시)에서 줄인다.
- **5열·6열·태그 CD는 출시 전에 돌려 볼 수 없다.** 이 PR은 develop으로 가므로 `ci-main-pr.yml`, `ci-main-push.yml`, `release.yml`은 돌지 않는다. 그래서 actionlint와 스크립트 로컬 확인에 기대야 한다. 미리 보려면 draft PR을 `main`으로 열 수 있지만(Ask first), 전체 포맷 적용 전이라 `format`은 실패한다.
- **필수 체크가 바뀐다.** main ruleset은 지금 `test`만 요구한다. `format`과 `release-build`를 직접 추가해야 A6이 성립한다. `develop/**`에는 ruleset이 없어서, develop PR CI가 실패해도 병합이 막히지 않는다.
- **`xcode-27` 러너를 확인해야 한다.**
  - 공개 저장소의 표준 러너라 무료로 보지만, 비용은 첫 실행 뒤에 확인해야 한다.
  - 러너 OS는 macOS 27.0.1로, 로컬(27.2)과 다르다.
  - 이미지 정책상 패치 버전(27.2 → 27.2.x)은 교체된다.
- **Release 빌드에서 Crashlytics 스크립트가 돈다.** 서명하지 않은 CI 빌드의 dSYM도 Release Crashlytics 프로젝트로 올라간다. 해가 없다고 보지만 확인하지 않았다.
- **Live job은 CI에서 처음 돈다.** `APP_SECRETS`에 Live가 쓸 실제 키(Unsplash, OpenWeather, Firebase Debug plist)가 다 있는지 확인하지 않았다.
- **바뀐 파일은 파일 전체를 검사한다.** 전체 포맷 적용 PR 전까지는 오래된 파일을 한 줄만 고쳐도 그 파일 전체를 포맷해야 한다. 또 파일 경로를 직접 넘겨도 `.swiftformat`의 `--exclude`(Core Data 생성 파일)가 적용되는지 확인하지 않았다.
- **전체 포맷 PR은 다른 브랜치와 충돌한다.** 열려 있는 브랜치(Swift Testing 마이그레이션 등)와 충돌하므로, 다른 브랜치가 없을 때 해야 한다.
- **main push가 취소되면 배포가 막힌다.** main에 연달아 병합하면 앞 커밋의 main push CI가 취소된다(기존 동작 유지). 그 커밋에 태그를 찍으면 `ci-check`가 실패하므로 CI를 다시 돌려야 한다.
- **`ci-check`는 워크플로 파일 이름에 의존한다.** `ci-main-push.yml`의 이름을 바꾸면 깨진다.
- **Integration 목록은 손으로 관리한다.** 두 플랜에 함께 넣어야 하고, 빠뜨리면 Unit에서도 돈다. Swift Testing 마이그레이션 뒤에는 태그로 바꾼다.

## 기각한 대안 (Rejected alternatives)

- **`ci.yml` 하나에 단계별 `if` 조건 두기:** 한 단계에서 무엇이 도는지 따로 읽을 수 없다. intent의 원하는 결과와 맞지 않는다.
- **재사용 워크플로(`workflow_call`) 하나에 입력값으로 단계 고르기:** 단계 파일에는 on/off 값만 남고 실제 명령은 공용 파일에 있다. 그래서 단계별로 읽고 고치기 어렵다. 체크 이름도 `호출 job / job` 형태로 바뀐다.
- **테스트 종류마다 job 나누기(unit·integration·ui 병렬):** job마다 약 30분씩 빌드를 다시 한다. 빌드 공유와 캐시는 다음 작업(CI 속도)에서 다룬다.
- **fastlane lane으로 테스트 실행하기:** 단계 파일에 `fastlane xxx`만 보이고, job마다 Ruby를 설치해야 한다. 배포처럼 서명·업로드가 필요한 곳에만 fastlane을 쓴다.
- **Lint를 별도 job으로 돌리기(SwiftLint 바이너리):** 빌드 플러그인이 이미 error를 막는다. 플러그인과 바이너리 두 곳의 버전을 맞춰야 한다.
- **Live를 `test` job 안의 `continue-on-error` 단계로 두기:** 실패해도 job이 초록색이라 결과가 묻힌다. `test-types.md`도 별도 job으로 정했다.
- **`macos-26` 러너에서 Xcode 27.2 고르기:** 그 이미지에는 Xcode 26.x만 있다.
- **macOS에서 Homebrew로 SwiftFormat 설치하기:** 버전을 고정할 수 없고, 1분짜리 검사에 macOS 러너를 쓴다.
- **`workflow_run`으로 main push CI가 끝난 뒤 배포하기:** 실행 시점표는 태그 push가 배포 트리거다. `workflow_run`에서는 태그를 알기도 어렵다.
- **UI 조합에 iOS 17 런타임 추가:** 사용자가 iOS 27.2 × 2기기로 정했다. 런타임 다운로드 시간과 Xcode 27 호환이 불확실하다.

## intent의 열린 질문 처리 (Open questions)

- UI 테스트의 OS·기기 조합 → 확정: iOS 27.2에서 iPhone 17e와 iPhone 18 Pro Max (사용자 결정)
- Integration 클래스 범위 → 확정: 테스트 대상이 Repository·ApiClient·영속화인 15개 (사용자 결정, R6)
- Live 실패 시 병합 차단 → 확정: 막지 않는다. 필수 체크에 넣지 않는다 (사용자 결정)
- 태그 커밋 CI가 실행 중일 때 → 확정: 최대 60분 기다린다 (R7)
- Lint 별도 실행 → 확정: 하지 않는다. 빌드 플러그인이 맡는다
- CI 스킴 → 확정: 테스트는 플랜이 붙은 `Danogotchi-dev`, Release 빌드는 배포와 같은 `Danogotchi`
- GitHub 러너의 Xcode 27.2 → 확정: `xcode-27` 이미지에 27.2(27B52)가 있다. `macos-26`에는 없다 (actions/runner-images, 2026-11-23 이미지)
- 단계별 설정 분리 방법 → 확정: 단계마다 워크플로 파일을 두고, 준비 과정과 문서 변경 판별은 composite action 두 개로 함께 쓴다

## (추가) 이 spec 밖에서 할 일

- **v2.5.0 출시 전 전체 포맷 적용 (사용자 결정, 2026-12-09):** main PR의 Format 검사에서 v2.5.0의 바뀐 Swift 파일 248개 중 177개가 걸린다. 출시 전에 별도 PR로 저장소 전체에 SwiftFormat을 적용하고, CLAUDE.md의 `swiftformat .` 금지 규칙을 없앤다.
- **GitHub ruleset 갱신:** main 필수 체크에 `format`과 `release-build`를 추가한다. `develop/**` ruleset을 만들지 정한다. 사용자가 직접 바꾼다.
- **README의 CI 설명:** `README.md:839`의 `fastlane test`는 v2.5.0 README를 고칠 때 함께 바꾼다.

## 승인 (Sign-off)
2026-12-09 Maekiee
