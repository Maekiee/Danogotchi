# Intent: CI를 테스트 실행 시점표대로 돌리기
Author: Maekiee / Status: approved / Created: 2026-12-09

## 문제 (Problem)

`docs/rules/test-types.md`는 "CI는 실행 시점표의 CI 칸을 따른다"고 정했지만, 지금 CI는 그 표대로 돌지 않는다. 2026-12-09 `develop/v2.5.0` 기준이다.

- develop PR에서는 CI가 돌지 않는다. `ci.yml`은 main PR과 main push에서만 실행된다.
- 어느 단계든 단위 테스트 타깃(`DanogotchiTests`) 전체만 돌린다. Format 검사, UI 테스트, Live, Release 빌드가 없고, Unit과 Integration을 나누지 않는다.
- 단계마다 돌릴 테스트가 다른데, 지금 CI는 워크플로 하나에 테스트 job 하나다.
- 문서에 적힌 `Unit.xctestplan`, `Integration.xctestplan`이 아직 없다. 그래서 Unit과 Integration을 따로 돌릴 수 없다.
- 태그를 push하면 그 커밋의 CI 결과와 상관없이 TestFlight에 배포된다.
- CI는 Xcode 26.6을 쓰지만, 프로젝트는 Xcode 27.2로 올라가 있다(`LastUpgradeCheck = 2720`).
- SwiftFormat은 기존 코드에 아직 적용하지 않았다. 저장소 전체를 검사하면 363개 중 257개 파일이 걸린다(2026-12-09 `swiftformat --lint .`).

## 원하는 결과 (Proposed outcome)

- CI가 실행 시점표의 3·5·6열대로 돈다.

  |  | 3. develop PR | 5. main PR | 6. main push |
  |---|---|---|---|
  | Format·Lint | ✓ | ✓ |  |
  | Unit | ✓ | ✓ | ✓ |
  | Integration | ✓ | ✓ |  |
  | UI Test 전체 | ✓ | ✓ (OS·기기 조합) |  |
  | Live |  | ✓ (별도 job) |  |
  | Release 빌드 |  | ✓ | ✓ |

- 단계(develop PR, main PR, main push, 태그 push)마다 CI 설정이 나뉘어 있어서, 한 단계에서 무엇이 도는지 따로 읽고 고칠 수 있다.
- Format 검사는 바뀐 파일만 본다.
- 태그 push 배포는 태그 커밋의 CI가 통과했을 때만 진행된다.
- CI가 로컬과 같은 Xcode 27.2로 빌드한다.
- `Unit.xctestplan`과 `Integration.xctestplan`으로 Unit과 Integration을 따로 돌린다.

## 영향받는 사용자와 시스템 (Affected users and systems)

앱 사용자에게는 바뀌는 것이 없다. PR을 올리는 개발자가 CI 결과를 보고, 태그를 push해 배포한다.

### CI·빌드 설정

- `.github/workflows/ci.yml`: 트리거(main PR·push), `changes`·`test` job, Xcode 26.6
- `.github/workflows/release.yml`: 태그 커밋이 main에 있는지만 확인한다. Xcode 26.6
- `fastlane/Fastfile`: `test` lane이 `Danogotchi` 스킴으로 `DanogotchiTests` 전체를 돌린다.
- `Danogotchi.xcodeproj/xcshareddata/xcschemes/`: `Danogotchi-dev` 스킴은 `AllTests`·`Smoke` 플랜을 쓰고, `Danogotchi` 스킴은 플랜을 쓰지 않는다.
- 새 파일: 저장소 루트의 `Unit.xctestplan`, `Integration.xctestplan` (`AllTests`·`Smoke`와 같은 위치)

### 테스트

- Integration: 문서에 적힌 `ApiClientTests`, `DefaultVocabBookRepositoryTests`, `SQLitePersistenceTests` 등
- Live: `DefaultWeatherRepositoryLiveTests`, `DefaultSearchThemeRepositoryLiveTests`, `FirestoreVocabBookRepositoryLiveTests`, `LiveSmokeUITests`
- UI Test: `DanogotchiUITests` 전체

### GitHub 설정

- 브랜치 보호의 필수 체크: 지금은 `test` job 기준이다. job을 나누면 영향을 받는다.
- secret `APP_SECRETS`: Secrets.xcconfig와 Firebase plist를 복원한다.

## 제약 (Constraints)

- 작업 브랜치는 `develop/v2.5.0`에서 만들어 `develop/v2.5.0`으로 PR을 보낸다. main에는 Smoke 플랜과 Xcode 27 프로젝트 설정이 없기 때문이다(CLAUDE.md 예외). 그래서 main PR용 job(5열)은 v2.5.0 출시 PR에서 처음 실제로 돈다.
- `release.yml`은 태그를 push해야만 돌고, 그러면 바로 TestFlight에 배포된다.
- 기존 코드에 SwiftFormat을 적용하지 않는다(`swiftformat .` 금지).
- UI 테스트 파일은 수정하지 않는다.
- Integration과 UI Test는 실제 API를 호출하지 않는다. 실제 API는 Live만 호출한다.
- 지금 CI의 동작은 유지한다.
  - 문서만 바뀐 PR·push는 테스트 job을 생략하고, 생략한 job은 필수 체크 통과로 처리한다.
  - 같은 브랜치에서 새 실행이 시작되면 이전 실행을 취소한다.
  - 배포는 취소하지 않고 순서대로 기다린다.
  - 태그 커밋이 main에 있는지 확인한다.

## 열린 질문 (Open questions)

- UI 테스트의 OS·기기 조합을 무엇으로 할 것인가? 최소 지원은 iOS 17.0이고, 로컬은 iPhone 17·iOS 27.2다.
- Integration에 넣을 클래스를 어디까지로 할 것인가? 문서의 세 개 말고도 Core Data·가짜 네트워크를 쓰는 테스트가 더 있다.
- Live가 실패하면 main PR 병합을 막을 것인가? 문서는 "API 응답이 바뀌었는지 먼저 확인하고 병합을 판단한다"고만 적었다.
- 태그를 push했을 때 태그 커밋의 CI가 아직 돌고 있으면 기다릴 것인가, 실패로 볼 것인가?
- Lint를 따로 돌릴 것인가? SwiftLint는 지금 빌드 플러그인이라 빌드 중에 함께 돈다.
- CI는 어느 스킴으로 돌릴 것인가? 지금 CI는 `Danogotchi`, 로컬 명령과 테스트 플랜은 `Danogotchi-dev`를 쓴다.
- GitHub 호스트 러너에 Xcode 27.2가 있는가? 지금 러너는 `macos-26`이다.
- 단계별 CI 설정을 어떻게 나눌 것인가? 단계마다 파일을 따로 둘 수도 있고, 한 파일 안에서 단계별로 나눌 수도 있다. 여러 단계에 반복되는 준비 과정(Xcode·Ruby 설치, secret 복원)을 어떻게 함께 쓸지도 정해야 한다.

## (추가) 결정

2026-12-09에 사용자가 쓴 단계별 워크플로 표와 `docs/rules/test-types.md`가 다른 두 곳을 확인했다. 두 곳 모두 `test-types.md`대로 한다.

- main PR CI에 Live를 별도 job으로 넣는다. 워크플로 표에는 Live가 없다.
- develop PR CI에서는 UI Test 전체를 항상 돌린다. 워크플로 표에는 "느리면 smoke"라고 적혀 있다.
