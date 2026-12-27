# Plan: 앱을 모듈로 나누기 (from intent.md 2026-12-25)
Source: ./spec.md
Status: approved

무엇을 왜 바꾸는지는 spec에 있다. 여기에는 순서, 확인 방법, 멈추는 때를 적는다.

## 바뀌는 파일 (Files that change)

괄호 안의 숫자는 PR 번호다.

- **새로 만드는 파일**
  - `Project.swift`, `Tuist.swift`, `Tuist/ProjectDescriptionHelpers/BuildSettings.swift`, `mise.toml` (1)
  - `scripts/measure-build.py` (1), `scripts/missing-strings.sh` (2), `.github/scripts/check-orphan-files.sh` (3)
  - `Danogotchi/Util/`의 `CrashReportSending.swift`, `AnalyticsSending.swift` (2)
  - `Danogotchi/Vendor/`의 `CrashlyticsSender.swift`, `AmplitudeSender.swift` (2)
  - `Danogotchi/Data/Local/StoreModel.swift` (2)
  - 테스트 `VendorConnectionTests.swift` (2), `AppColorTests.swift` (5)
  - `DanogotchiPreviews/PreviewHostApp.swift` (6)
  - `docs/records/app-modularization.md` (1)
- **옮기는 파일**
  - `Package.resolved` → `.package.resolved` (1)
  - Firestore 저장소와 DTO 2개 → `Danogotchi/Vendor/` (2)
  - 테스트 101개, 도우미 14개, `Fixtures` → `DanogotchiTests/`의 하위 폴더 (3)
  - `Danogotchi/Testing/` → `Danogotchi/DomainTesting/` (3)
  - 색 28개 → `Danogotchi/DesignSystem/Colors/` (5)
  - 화면 폴더 21개 → `Danogotchi/Feature/<묶음>/` (7)
- **고치는 파일**
  - 거의 모든 Swift 파일의 import와 접근 수준 (3~7)
  - `fastlane/Fastfile`, 워크플로 5개, 액션 3개 (0, 1, 3)
  - 테스트 플랜 3개 (3, 4, 6), `Localizable.xcstrings` (2)
  - `.swiftlint.yml` (1~7), `.swiftformat`과 `.gitignore` (1)
  - spec의 "문서" 표에 있는 문서 7개
- **지우는 파일:** Git이 추적하던 `Danogotchi.xcodeproj` 안의 파일 (1)

## 작업 순서 (Order of work)

### 사용자가 할 일

- **1번 PR 전:** mise를 설치한다(`brew install mise`). 로컬 훅과 `.mobilebuildmcp/config.yaml`을 고쳐도 되는지 답한다.
- **1·5·7번 PR을 머지한 뒤:** 배포 미리 보기용 초안 PR을 올려도 되는지 답한다. 세 번을 미리 허락해도 된다.
- **5·6·7번 PR:** Xcode에서 Preview를 확인한다.
- **모든 PR:** 직접 머지한다. 앞 PR이 머지되면 다음 PR을 시작한다.

### 모든 PR에 공통

- 1번부터 7번까지는 `develop/v2.7.0`에서 브랜치를 만들고 그 브랜치로 PR을 보낸다.
- 단계 하나(예: 1-3)를 커밋 하나로 한다. 파일을 옮기기만 하는 변경(`git mv`)은 따로 커밋한다.
- 어긋난 린트와 문서는 그 PR에서 고친다. 고친 린트 규칙은 위반 코드를 넣어 걸리는지 본다.
- PR 전에 아래를 확인하고 `/request-review`로 넘어간다.
  - Unit과 Integration(iOS 27.2, 26.5), UI 테스트 전체(iOS 27.2, 재시도 1회)
  - 앱에서 바뀐 화면 열어 보기
  - 3번부터는 Release 빌드. `@testable import`나 `#if DEBUG` 때문에 Release에서만 나는 오류를 찾는다.

### 0번. 배포 확인 (`chore/ci-release-signing` → `main`)

- [x] 0-1. intent·spec·plan을 `docs/app-modularization` 브랜치(`develop/v2.7.0`에서 만듦)에 커밋한다. PR은 0-4에서 올린다.
- [x] 0-2. `Fastfile`의 서명과 빌드(`match`, `build_app`)를 `build_signed`로 떼어, `release`와 새 lane `verify_release`가 함께 쓴다.
  - `verify_release`는 버전 0.0.1을 넘겨 `.ipa`를 만든다. 그 안의 버전이 같은지, dSYM을 올리는 도구가 있는지 확인한다. 업로드하지 않는다.
- [x] 0-3. `ci-main-pr.yml`의 `release-build`가 `verify_release`를 돌리게 한다. 서명용 비밀값은 `MATCH_*` 2개만 넘긴다.
  - 확인(A11): 이 PR의 `release-build`가 통과한다. 버전이 다른 가짜 `.ipa`로는 실패하는지 로컬에서 본다.
- [x] 0-4. 머지된 `main`을 `docs/app-modularization`에 합치고 develop으로 PR을 올린다.
  - 앱 코드가 그대로라서, 이 PR의 CI 실행을 시간 비교의 기준으로 쓴다. 실행 번호를 적어 둔다.

### 1번. Tuist로 바꾸기 (`refactor/tuist-project`)

- [x] 1-1. `scripts/measure-build.py`를 만들고 "지금" 값을 재서 기록 문서에 적는다.
  - 확인: 스크립트가 고친 파일을 되돌려 놓는다(`git status`가 깨끗하다).
- [x] 1-2. 타깃 3개의 빌드 설정(Debug, Release)과 앱의 빌드 단계를 저장소 밖에 저장한다. 1-3에서 비교한다.
- [x] 1-3. 프로젝트를 Tuist로 만들고 옛 프로젝트 파일을 지운다. 타깃은 지금처럼 3개다.
  - 시험판 설정(`docs/private/v2.7.0-modularization-trial/`)에서 시작한다. 거기에 없는 `Danogotchi` 스킴과 Crashlytics 실행 스크립트를 더한다.
  - spec의 "바꾸는 값 네 가지"는 아직 넣지 않는다. 2번부터 5번까지 필요한 PR에서 켠다.
  - 확인: 1-2와 비교해 까닭을 아는 차이만 남는다. 예: 빈 Embed Frameworks 단계, 리소스에 잘못 들어 있던 `.gitignore`
- [x] 1-4. CI와 배포를 바꾼다.
  - `setup`: `jdx/mise-action@v5`로 Tuist를 설치한다. 저장소의 캐시 한도가 거의 차서 이 액션의 캐시는 끈다.
  - `packages`: 캐시를 복원한 뒤 프로젝트를 생성한다. 캐시 키의 앞부분을 바꾼다.
  - 워크플로 5개와 `Fastfile`: `-workspace`로 바꾼다. `release.yml`에는 `packages`를 더한다.
  - 확인(A10): develop PR CI가 통과한다.
- [x] 1-5. 로컬 훅에 생성 명령을 더하고 `.mobilebuildmcp`를 workspace로 바꾼다.
  - 확인(A6): 새 worktree가 바로 빌드된다.
- [x] 1-6. `CLAUDE.md`의 명령, `tca-rules.md` 8-1, `image-pipeline-fixtures.md`의 측정 명령을 고친다. SwiftLint와 SwiftFormat에서 `Derived`를 뺀다.
- [x] 1-7. 머지한 뒤 배포 미리 보기를 돌린다. 실패하면 고칠 때까지 2번을 시작하지 않는다.
  - 결과: #92의 `release-build`가 통과했다(run 51913269859). 서명, 내보내기, 버전 확인, dSYM 업로드 도구 찾기까지 돌았다.

### 2번. 외부 SDK, 모델, 문구 (`refactor/vendor-sdk`)

- [x] 2-1. `Util`에 프로토콜 2개를 만들고, Firebase와 Amplitude를 부르던 코드를 `Vendor`로 옮긴다.

  ```swift
  protocol CrashReportSending: Sendable {
      func setUserID(_ id: String)
      func setValue(_ value: Any, forKey key: String)
      func record(_ error: NSError)
      func log(_ message: String)
  }

  @MainActor
  protocol AnalyticsSending {
      func track(name: String, properties: [String: Any])
      func screenViewed(_ name: String)
  }
  ```

  - `CrashReporter`와 `AnalyticsReporter`에 `connect(_:)`를 더한다. 기록하는 API는 그대로다.
  - `AppDelegate`가 `FirebaseApp.configure()` 바로 뒤에 Crashlytics를 연결한다. Amplitude는 지금처럼 테스트 실행이 아닐 때만 연결한다.
  - 빈 API 키를 막는 코드는 `AmplitudeSender.init?`로 옮긴다. 빈 키 테스트는 이 `init`이 `nil`인지 확인하게 고친다.
- [x] 2-2. `DefaultRemoteVocabBookRepository`, `TopicDTO`, `TopicVocabsDTO`를 `Vendor`로 옮긴다.
- [x] 2-3. `CoreDataStack`이 모델을 인자로 받게 하고, 모델은 `StoreModel`이 읽는다. 저장 이름 `"Model"`은 바꾸지 않는다.
- [x] 2-4. 문구 219개를 `manual`로 바꾸고 `missing-strings.sh`를 넣는다.
- [x] 2-5. 확인한다.
  - A13: `VendorConnectionTests`가 통과하고, 연결하는 줄을 빼면 실패한다.
  - A14: Debug 앱의 실행 로그에서 `screen_viewed`의 이름과 순서가 1번 PR의 앱과 같다.
  - `missing-strings.sh`가 늘 나오는 10개만 출력한다.

### 3번. `Domain`, `Util`, `DomainTesting` (`refactor/module-domain`)

- [x] 3-1. 테스트를 폴더로 나눈다.
  - `App` 17개: `*LiveTests` 3개와 아래 타입의 테스트 14개
    - `AnalyticsReporter`, `ApiRouter`, `CrashContext`, `CrashReportPolicy`, `DefaultAppearanceApplier`, `DefaultAppEnvProvider`, `DefaultSearchThemeRepository`
    - `DefaultWeatherRepository`, `LiveClients`, `PhotoCropScrollView`, `SceneLifecycleLogger`, `TopicDTO`, `TopicVocabsDTO`, `WaterfallColumns`
  - `Domain` 27개: `Domain`과 예시 값만 쓰는 것
  - `Data` 25개: `Data`, `Core`, `Util`을 쓰는 것
  - `Feature` 32개: 나머지
  - 도우미: `Support/{Base,Core,Domain,Data,Feature,FeatureSetup}`에 둔다. 여러 레이어가 섞인 `PetTestSupport`, `StudyStatsTestSupport`, `NetworkTestSupport`는 파일을 나눈다.
  - `Domain`과 `Data`의 테스트가 TCA를 쓰지 않게, 그 도우미의 `ComposableArchitecture` import를 `ConcurrencyExtras`로 바꾼다.
  - 함께 고칠 경로: `boot-simulator.sh`의 사진, 린트의 테스트 규칙 4개, `core-data.md`의 `testModel`
- [x] 3-2. `Testing`을 `DomainTesting`으로 바꾼다. 경로에 `Testing`이 있는 린트 규칙 9개도 고친다.
- [x] 3-3. `Util`을 먼저 모듈로 떼어 방법을 확인하고, `Domain`과 `DomainTesting`을 뗀다.
  - `public`은 컴파일 오류가 가리키는 선언에만 붙인다. 양이 많은 `Domain`은 일회용 스크립트로 붙이고, 스크립트는 커밋하지 않는다.
  - 린트: `public`이 붙은 선언도 검사하게 고치고, 앱 코드의 `@testable import`를 막는 규칙을 더한다.
- [x] 3-4. `DomainTests` 타깃과 `Domain` 스킴을 만들고 테스트 플랜 3개에 넣는다. 타깃이 컴파일하는 폴더는 최종 구조에서 아래와 같다.
  - `DomainTests`: `Domain`, `Support/{Base,Domain}`
  - `DataTests`(4번): `Data`, `Support/{Base,Core,Domain,Data}`
  - `FeatureTests`(6번): `Feature`, `Support/{Base,Domain,Feature,FeatureSetup}`
  - `DanogotchiTests`: `App`, `Support/{Base,Core,Domain,Data,Feature}`. 아직 떼지 않은 폴더도 여기서 컴파일한다.
- [x] 3-5. CI `test` job에 검사 2개를 넣는다.
  - `check-orphan-files.sh`: `tuist dump project`에서 타깃 폴더를 읽어, 그 밖에 있는 Swift 파일을 찾으면 실패한다.
  - `tuist inspect dependencies --only redundant`: 쓰지 않는 모듈 의존을 찾는다.
- [x] 3-6. 확인한다.
  - A4: `Domain` 스킴의 테스트가 앱을 빌드하지 않고 끝난다.
  - A5: 파일을 더하고, 지우고, 이름을 바꾼 뒤 다시 생성하지 않아도 빌드된다.
  - 타깃 폴더 밖에 파일을 두면 `check-orphan-files.sh`가 실패한다.

### 4번. `Core`, `Data`, `Vendor` (`refactor/module-data`)

- [x] 4-1. 세 모듈을 차례로 뗀다. `Data`는 하위 폴더 5개를 하나씩 적는다.
- [x] 4-2. `StudyStatsMigration`과 테스트의 `testModel`, `legacyModel()`이 `StoreModel`로 모델을 찾게 한다.
- [x] 4-3. `DataTests` 타깃과 `Data` 스킴을 만들고 테스트 플랜 3개에 넣는다.
- [x] 4-4. 확인한다.
  - A1: `main`의 앱에서 펫, 단어장, 학습 기록, 설정을 만들고 새 앱을 덮어 설치한다. 모두 그대로 보인다. 옛 모델의 저장소는 `StudyStatsMigrationTests`로 확인한다.
  - A9: `Domain`, `Data`, `Core`만 쓰는 임시 위젯 타깃을 빌드하고, Firebase·Amplitude·TCA 심볼이 없는지 본다. 이 타깃은 커밋하지 않는다.

### 5번. `DesignSystem` (`refactor/module-design-system`)

- [x] 5-1. 고치기 전에 주요 화면을 한국어와 일본어, 라이트와 다크로 찍어 둔다.
- [x] 5-2. 색 28개를 `DesignSystem/Colors/Colors.xcassets`로 옮긴다. `backgroundColor`는 시작 화면이 쓰므로 `App`에도 하나 둔다.
- [x] 5-3. 모듈로 뗀다. 하위 폴더 4개를 하나씩 적고, Xcode의 색 심볼 생성을 끈다.
  - `AppColor.swift`의 28줄을 `DesignSystemAsset.coral.swiftUIColor` 같은 형태로 바꾼다.
  - 스프라이트를 찾는 2곳(`SpriteSheetLoader`, `SpriteSheetManifest`)은 `Bundle.main`을 `Bundle.module`로 바꾼다.
- [x] 5-4. `AppColorTests`로 색 토큰 30개를 확인한다. 토큰 하나를 없는 색으로 바꾸면 실패하는지도 본다.
- [x] 5-5. 확인한다.
  - A3: 5-1과 같은 화면을 찍어 비교한다.
  - Preview 14개(사용자)
- [x] 5-6. 머지한 뒤 배포 미리 보기를 돌린다.
  - 결과: #97의 `release-build`가 통과했다(run 51963612505). 서명, 내보내기, 버전 확인을 마쳤고, 리소스 번들 2개(`DesignSystem`, `Data`)도 배포용 앱에 들어갔다.

### 6번. `Feature`, 1차 끝 (`refactor/module-feature`)

- [x] 6-1. `AppView`가 `init()`에서 Store를 만들고, `AppDelegate`는 `AppView` 하나를 갖게 한다.
- [x] 6-2. `Feature`를 모듈로 뗀다. 공개하는 것은 `AppView`, `StudyStatsFlowFeature`, `StudyStatsFlowView`, Client 13개와 이들이 드러내는 타입이다.
- [x] 6-3. `FeatureTests` 타깃과 `Feature` 스킴을 만들고 테스트 플랜 3개에 넣는다.
- [x] 6-4. 의존 방향 린트 4개를 지우고 2개를 줄인다.
- [x] 6-5. 시간을 재서 기록 문서의 "1차 뒤"에 적는다.
  - 로컬: `measure-build.py`
  - CI: 0-4의 기준 실행과 이 PR의 실행을 같은 날 번갈아 5번씩 다시 돌린 중앙값. 머지한 뒤에 재서 마지막 문서 PR에 적는다.
- [x] 6-6. 확인한다.
  - A7: `Domain`에서 `Util`을, `Feature`에서 `Data`를 import하면 빌드가 실패한다.
  - Preview 32개(사용자)

### 7번. `Feature`를 6개로, 2차 끝 (`refactor/feature-modules`)

- [x] 7-1. 화면 폴더를 `Feature/<묶음>/` 아래로 옮긴다. 경로가 바뀌는 린트 규칙 12개를 고친다.
- [x] 7-2. `FeatureSupport`, 네 묶음, `FeatureMain` 순서로 뗀다. 네 묶음에서는 `FeatureMain`이 띄우는 흐름과 Client만 공개한다.
- [x] 7-3. 6-5와 같은 방법으로 시간을 재고 기록 문서를 완성한다.
- [x] 7-4. `architecture-rules.md`의 "보류" 절을 지우고, 정한 것을 규칙에 넣는다.
- [x] 7-5. 확인한다.
  - A7: `FeatureLibrary`에서 `FeatureQuiz`나 `Data`를 import하면 빌드가 실패한다.
  - A8: 다른 모듈에서 단어장의 셀을 쓰면 빌드가 실패한다.
  - A14: 2-5와 같은 방법으로 확인한다.
  - Preview 32개(사용자)
- [x] 7-6. 머지한 뒤 배포 미리 보기를 돌리고, 시험판 자료(`docs/private/v2.7.0-modularization-trial/`)를 지운다.
  - 결과: #100의 `release-build`가 통과했다(run 52069640089). 최종 구조로 서명, 내보내기, 버전 확인을 마쳤다. 같은 실행에서 UI 테스트 전체(iPhone 17e, iPhone 18 Pro Max)와 실제 API 테스트도 통과했다.

## 위험 (Risks)

- **가장 위험한 단계는 5번이다.** 색을 번들에서 찾지 못해도 기존 단위 테스트는 통과하고 화면만 깨진다. `AppColorTests`, UI 테스트 전체, 화면 비교로 찾는다.
- **3번은 양이 가장 많다.** `Domain` 타입 147개 중 144개를 공개한다. 실제 `public` 전환은 단어장과 메인 묶음만 시험했다. 타입이 8개인 `Util`로 방법을 먼저 확인한다.
- **1번은 서명과 dSYM 업로드에 영향을 준다.** 시험하지 못한 부분이라, 머지하자마자 배포 미리 보기로 확인한다.
- **4번에서 모델을 찾지 못하면 기존 사용자의 저장소가 열리지 않는다.** 덮어 설치와 `StudyStatsMigrationTests`로 확인한다.
- **`main`에 핫픽스가 들어가면 `project.pbxproj`가 충돌할 수 있다.** 파일을 지우는 쪽을 고르고, 바뀐 설정은 `Project.swift`에 옮긴다.

멈추고 묻는 때

- 1번에서 까닭을 모르는 빌드 설정 차이가 남았다.
- Preview가 깨졌다. Debug만 dynamic으로 바꿀지 묻는다.
- CI `test` job이 15% 넘게 늘었다.
- 테스트의 검증 내용, 모듈 목록, 의존 방향을 바꿔야 한다.

## 선택하지 않은 방법 (Alternatives not chosen)

- **PR 하나로 끝내기:** 거의 모든 파일이 바뀌어 리뷰하기 어렵고, 어느 단계에서 깨졌는지 찾기 어렵다.
- **`Feature`부터 떼기:** 아래 레이어가 앱 타깃에 남아 있으면 `Feature`가 그것을 import할 수 없다.
- **모든 선언에 `public`을 붙이고 나중에 줄이기:** 필요 없는 `public`은 오류가 나지 않아 그대로 남는다.
- **검사할 폴더 목록을 스크립트에 적기:** `Project.swift`와 늘 맞춰야 한다.

## 증명 (Proof)

- **동작(A2):** 기존 Unit 442개, Integration 92개, UI 43개가 이름과 개수 그대로 통과한다.
- **데이터와 화면(A1, A3):** 덮어 설치한 결과와 전후 스크린샷을 PR에 붙인다.
- **의존 방향(A7, A8, A9):** 일부러 낸 빌드 오류와 위젯의 심볼 확인 결과를 PR에 적는다.
- **시간:** 한 줄 고치고 테스트하는 시간이 `Domain`과 `Data`는 지금의 50% 이하, `Feature`는 70% 이하다. 못 미치면 더 나누지 않고 원인을 기록한다.
- **배포(A11, A12):** 배포 미리 보기 3번이 통과하고, v2.7.0 태그가 TestFlight에 올라간다.
- **기록:** `docs/records/app-modularization.md`에 시작 전, 1차 뒤, 2차 뒤의 값이 모두 있다.

## 계획 변경 기록 (Deviations)

- 2026-12-26, 작업 순서: 앞 PR의 리뷰와 머지를 기다리는 동안 다음 PR을 그 브랜치 위에서 미리 작업한다. PR은 앞 PR이 머지된 뒤에 올린다. 배포 미리 보기(1-7, 5-6)가 실패하면 다음 PR을 올리지 않고 먼저 고친다.
- 2026-12-26, 0-2: `build_signed`가 하는 일 두 가지를 더했다.
  - 인증서를 받은 뒤, 빌드에 필요 없는 비밀값 3개를 환경 변수에서 지운다. 빌드 중에 도는 패키지와 스크립트가 읽지 못하게 한다.
  - 넘긴 버전과 빌드 번호가 `.ipa`에 들어갔는지 확인한다. 그래서 실제 배포도 업로드하기 전에 확인한다.
- 2026-12-26, spec의 "지금" 앱 크기: 시험판에서 잰 93,096KB를 89,016KB로 바로잡았다. 기록 문서에 적은 방법으로 다시 잰 값이다.
- 2026-12-26, 1-3: SwiftLint와 SwiftFormat에서 `Derived`를 빼는 일을 1-6에서 당겨 왔다. Tuist가 생성한 파일이 린트에 걸려 빌드가 실패하기 때문이다.
- 2026-12-26, 1-4: 컴파일 캐시 키를 spec에 적은 `Project.swift`, `Tuist.swift`, `Tuist/` 대신 생성된 `project.pbxproj`로 만든다. Tuist 버전이 바뀐 것도 반영되고, 주석이나 스킴만 고쳤을 때는 캐시를 새로 채우지 않는다.
- 2026-12-26, 1-4: 외부 액션 3개(`setup-xcode`, `mise-action`, `setup-ruby`)를 태그 대신 커밋으로 고정했다. 서명용 비밀값을 쓰는 job에서 도는데, 태그는 다른 커밋으로 옮겨질 수 있다. 새 버전은 저절로 들어오지 않으므로 직접 올린다.
- 2026-12-26, 1-3: `Danogotchi` 스킴이 테스트 대상을 따로 적지 않고 `Danogotchi-dev`와 같은 테스트 플랜을 쓰게 한다. 따로 적으면 뒤 PR에서 더하는 테스트 타깃이 이 스킴에서만 빠진다.
- 2026-12-26, 1-3: spec의 파일 목록에 없던 `Workspace.swift`를 더했다. 옛 프로젝트에 있던 `LastUpgradeCheck` 값을 넣고, Tuist가 자동으로 만드는 스킴 2개(`Danogotchi-Workspace`, `Generate Project`)를 끈다. 스킴 목록이 이전과 같아진다.
- 2026-12-26, 3-3: `Sendable`은 `case`가 있는 enum에만 적는다. `AppLogger`, `ImageDecoder`처럼 함수와 상수만 묶은 enum은 값을 만들 수 없어 필요 없다.
- 2026-12-26, 3-1: 측정용 사진(`Fixtures/ImagePipeline`, 26.8MB)은 spec에 적은 `Support/Base`가 아니라 `DanogotchiTests/Data`에 둔다. `Support/Base`는 모든 테스트 타깃이 함께 넣는 폴더라, 사진이 테스트 번들마다 복사되기 때문이다.
- 2026-12-26, 4-3: 테스트용 `DefaultSpeechSynthesizer(playsAudio: false)`가 음성 합성기를 만들지 않게 고쳤다. 앱 없이 도는 `DataTests`에서 합성기를 여러 개 이어서 만들면 iOS 26.5의 음성 라이브러리가 가끔 죽는다. 앱에서 쓰는 동작은 그대로다.
- 2026-12-26, 4-4: 엔티티 4개의 `@NSManaged` 속성을 `+CoreDataProperties` 확장에서 클래스 안으로 옮겼다. 정적 모듈에 든 확장은 Release 링크에서 빠질 수 있다. A9처럼 `Domain`, `Data`, `Core`만 쓰는 임시 앱을 Release로 빌드했더니, 펫의 레벨과 경험치가 오류 없이 틀리게 읽혔다. 앱은 TCA가 넣어 주는 링커 옵션 `-ObjC` 덕분에 괜찮았지만, 위젯에는 TCA가 없다. 확장에 다시 쓰지 못하게 린트 규칙 `managed_property_in_extension`을 더했다.
- 2026-12-26, 3-4: `DanogotchiTests`에서 `Support/Data`(4번)와 `Support/Feature`(6번)를 뺐다. 이 폴더를 쓰는 테스트가 모두 `DataTests`와 `FeatureTests`로 옮겨 갔다. `Support/Feature`를 `FeatureTests`만 쓰게 되어, 따로 두었던 `Support/FeatureSetup`도 합쳤다.
- 2026-12-26, 4-1: Amplitude 키를 `APIConfig` 대신 `AppDelegate`가 `Info.plist`에서 읽는다. `Data`에서 Amplitude를 떼어 냈는데 키만 남아 있었다.
- 2026-12-26, 4-3: 모듈 스킴에 두 가지를 더했다.
  - 커버리지를 켠다. 앱 스킴은 켜져 있어서, 다르면 두 스킴을 오갈 때마다 같은 모듈을 다시 컴파일한다(파일 400개 안팎).
  - `Data` 스킴은 `Unit.xctestplan`처럼 측정용 테스트(`ImagePipelineMeasurementTests`)를 건너뛴다. 테스트 시간의 대부분을 이 테스트가 썼다.
- 2026-12-26, 5-3: Xcode의 색 심볼 생성을 `DesignSystem`뿐 아니라 모든 모듈에서 끈다. static 모듈이면 어디서나 앱 번들을 찾아 색이 투명해지기 때문이다.
- 2026-12-26, 5-4: spec에 없던 검사 두 가지를 더했다.
  - `LaunchBackgroundColorTests`: 시작 화면 배경색이 `App`과 `DesignSystem`에 하나씩 있게 되어, 한쪽만 고치면 실패하게 한다.
  - `swiftui_system_color`: 화면에서 Tuist가 만든 `DesignSystemAsset`을 바로 쓰면 막는다. 색은 `AppColor`로만 쓴다.
- 2026-12-26, 5-5: Preview는 사람이 여는 대신 Xcode의 MCP 도구 `RenderPreview`로 그려서 확인했다. 14개 모두 오류 없이 그려졌다. 6번과 7번도 같은 방법으로 확인한다.
- 2026-12-26, 6-2: 다른 모듈에 공개하는 TCA의 `@Reducer` 타입과 `Action`, `Delegate`에는 `Sendable`을 적지 않는다. spec은 공개하는 struct와 enum에 모두 적으라고 했지만, TCA가 요구하지 않고, 하나에 적으면 안에 담긴 하위 화면의 `Action`에도 모두 적어야 하기 때문이다.
- 2026-12-26, 6-5: 측정 스크립트가 고치는 줄이 컴파일 결과를 바꾸지 않아 링크 시간이 빠져 있었다. 결과가 바뀌는 줄로 고치고 나누기 전부터 다시 쟀다. 목표는 spec의 숫자(`Domain` 9.6초, `Data` 9.4초, `Feature` 13.2초, 클린 빌드 18.7초)를 그대로 쓴다. 앱 크기도 커버리지 계측이 들어가는 `build` 대신 배포와 같은 `archive`로 다시 쟀다.
- 2026-12-26, 6-6: Preview용 앱 `DanogotchiPreviews`와 `Previews` 스킴을 더했다.
  - `Feature`를 모듈로 떼자 `Danogotchi-dev` 스킴에서 화면 Preview 32개가 모두 죽었다. Xcode는 static 모듈의 Preview를 띄울 때 TCA를 따로 한 벌 더 올린다. 앱에도 TCA가 있어서, 그 안의 `UIKitNavigation`이 같은 메서드를 두 번 바꿔치기하고 끝없이 되풀이된다.
  - 이 앱은 글꼴, 이미지, 문구만 담고 `Feature`를 링크하지 않는다. 그래서 TCA가 한 벌만 올라오고, Preview가 나누기 전과 같게 나온다. 배포하는 앱과 CI 빌드에는 들어가지 않는다.
  - spec에 적은 대응인 "Debug만 dynamic"은 시험했더니 링크가 실패해서 쓰지 않았다. TCA가 간접으로 넘겨주던 라이브러리 5개를 모듈에 직접 적어야 한다.
- 2026-12-27, 6-5와 7-3: CI 시간은 PR을 머지해 `develop`에 컴파일 캐시가 저장된 뒤에 잰다. 6번과 7번의 값은 마지막 문서 PR에 함께 적는다. PR은 캐시를 저장하지 않아서, 머지 전에 다시 돌리면 옮긴 파일을 매번 새로 컴파일한다. 기준 실행(#90)은 캐시가 모두 맞은 실행이라 조건이 다르다.
- 2026-12-26, 7-1: 경로를 고친 린트 규칙은 12개가 아니라 13개다. `Common`과 `Shared` 폴더를 막는 `ambiguous_folder`가 레이어 바로 아래만 봐서, 묶음 폴더 안도 보게 고쳤다.
- 2026-12-27, 7-4: `CLAUDE.md`에서 "SwiftLint가 잡지 못하는 의존 방향도 지킨다" 줄을 지웠다. 그 줄에 적힌 `Core`·`Util`에서 `Domain`을, `DesignSystem`에서 `Feature`의 모듈을 import하는 경우는 모두 빌드가 실패하고, 윗줄에 같은 내용이 있다.
- 2026-12-27, 작업 순서: 7번 PR은 6번의 CI 시간 비교가 끝나기 전에 올리고, 머지는 결과를 본 뒤에 한다(사용자 결정). 비교가 몇 시간 걸려서 그동안 7번의 CI를 먼저 돌린다. 15%를 넘으면 머지하지 않고 더 나눌지부터 정한다.
- 2026-12-27, 6-5와 7-3: 두 실행을 번갈아 돌리지 않고 회차마다 함께 시작했다. 시간대에 따라 러너 빠르기가 달라지는 영향을 똑같이 받게 하려는 것이다.
- 2026-12-27, 7-3: CI 시간이 나누기 전의 115.9%로 한도(115%)를 0.9%p 넘었다. 까닭을 기록 문서에 적고 그대로 두었다(사용자 결정). 바뀐 코드가 없는 실행끼리 비교한 값이다. 로컬에서 같은 조건으로 재면 빌드가 13% 늘었고, `Feature`만 고친 경우는 오히려 13% 줄었다. 6번까지만 나눴을 때도 11% 늘어서, 7번을 되돌려도 얻는 것이 적다.
