# Spec: 앱을 모듈로 나누기
Source: ./intent.md
Status: approved

## 목표 (Objective)

코드를 고치고 테스트하는 개발자와 Claude를 위한 작업이다. 타깃 하나에 모인 앱 코드를 Tuist로 여러 모듈로 나눈다. 그러면 위젯이 필요한 코드만 가져다 쓸 수 있고, 잘못된 의존을 컴파일러가 막고, 고친 모듈만 빌드해 테스트할 수 있다.

성공하면 아래 상태가 된다.

- 앱 코드가 모듈 13개(레이어 7개, Feature 6개)와 이를 조립하는 `App`으로 나뉜다.
- 위젯 타깃이 `Domain`, `Data`, `Core`만으로 저장소를 읽고 빌드된다. Firebase, Amplitude, TCA는 따라오지 않는다.
- 선언하지 않은 모듈을 import하면 빌드가 실패한다.
- 한 줄을 고치고 그 테스트를 돌리는 시간이 `Domain`과 `Data`는 절반 이하가 되고, `Feature`는 30% 이상 줄어든다.
- 사용자가 쓰는 기능의 동작과 모습, 저장된 데이터는 지금과 같다.
- CI와 태그 배포가 지금처럼 동작한다. 서명과 내보내기가 되는지는 태그를 찍기 전에 main PR에서 안다.
- 전후 비교 자료가 `docs/records/app-modularization.md`에 남는다.

설계는 저장소 밖에 만든 시험판에서 먼저 확인했다. 잰 값과 아직 확인하지 못한 것은 "(추가) 시험 결과"에 적었다.

## 사용자 시나리오와 인수 조건 (User stories & acceptance criteria)

- 앱 사용자는 업데이트한 뒤에도 지금과 같은 앱을 쓴다.
  - 인수 조건:

    |  | Given | When | Then |
    |---|---|---|---|
    | A1 | 나누기 전 앱에서 펫, 단어장, 학습 기록, 설정을 만들었다. 옛 모델로 만든 저장소(v2.1.0 이하)도 포함한다 | 나눈 앱을 덮어 설치하고 연다 | 데이터와 설정이 그대로 보인다 |
    | A2 | 모든 화면 흐름 | UI 테스트 전체를 돌린다 | 시나리오와 검증 내용을 바꾸지 않고 통과한다 |
    | A3 | 언어가 한국어나 일본어이고, 화면 모드가 라이트나 다크다 | 주요 화면을 연다 | 문구, 색, 글꼴, 아이콘, 스프라이트가 나누기 전과 같다 |

- 개발자는 고친 모듈만 빌드해 테스트한다.
  - 인수 조건:

    |  | Given | When | Then |
    |---|---|---|---|
    | A4 | `Domain`의 계산 규칙 한 줄을 고쳤다 | `Domain` 스킴으로 그 테스트를 돌린다 | 앱을 빌드하거나 실행하지 않고 결과가 나온다 |
    | A5 | 모듈 폴더에서 Swift 파일을 더하거나 지우거나 이름을 바꿨다. 화면 폴더를 더했다 | 빌드한다 | 프로젝트 파일을 고치거나 다시 생성하지 않아도 반영된다. 예외는 "프로젝트를 생성하는 때"에 적은 것뿐이다 |
    | A6 | 새 worktree를 만들었다 | 생성 명령 하나를 실행한다(로컬 훅이 있으면 자동) | 바로 빌드된다 |

- 개발자는 의존 방향을 어기면 바로 안다.
  - 인수 조건:

    |  | Given | When | Then |
    |---|---|---|---|
    | A7 | `Domain`이 `Util`을, `FeatureLibrary`가 `Data`나 `FeatureQuiz`를 import했다 | 빌드한다 | 빌드가 실패한다 |
    | A8 | 공개하지 않은 타입이 있다(예: 단어장의 셀) | 다른 모듈에서 쓴다 | 컴파일 오류가 난다 |
    | A9 | 위젯 타깃이 `Domain`, `Data`, `Core`만 선언하고, 저장소를 열어 펫을 읽는다 | 빌드한다 | 성공하고, 결과물에 Firebase·Amplitude·TCA 심볼이 없다 |

- CI와 배포는 지금처럼 동작하고, 배포 문제를 태그 전에 알려 준다.
  - 인수 조건:

    |  | Given | When | Then |
    |---|---|---|---|
    | A10 | develop PR을 올렸다 | CI가 돈다 | 프로젝트를 생성해 빌드하고 Unit, Integration, Smoke가 통과한다 |
    | A11 | main PR을 올렸다 | CI가 돈다 | 지금 검사에 더해, 배포와 같은 방법으로 서명하고 내보낸다. 업로드는 하지 않는다 |
    | A12 | `main`의 커밋에 `v*` 태그를 push했다 | 배포가 돈다 | 지금처럼 TestFlight에 올라간다 |

- 오류 기록과 사용 기록은 끊기지 않는다.
  - 인수 조건:

    |  | Given | When | Then |
    |---|---|---|---|
    | A13 | 앱을 시작했다 | 연결 상태를 확인한다 | Crashlytics 전송이 연결되어 있다(`VendorConnectionTests`) |
    | A14 | Debug 앱을 실행했다 | 화면을 옮겨 다니며 실행 로그를 본다 | Amplitude로 보낸 `screen_viewed`의 이름과 순서가 지금과 같다 |

## 요구사항 (Requirements)

- **도구:** 프로젝트를 Tuist로 생성한다. Tuist 버전은 mise로 로컬과 CI에서 같게 고정한다.
- **1차(레이어):** `Domain`, `Util`, `Core`, `Data`, `DesignSystem`, `Vendor`, `DomainTesting`, `Feature`로 나누고 `App`이 조립한다.
- **2차(Feature):** `Feature`를 흐름 5묶음과, 여러 묶음이 함께 쓰는 코드 1묶음으로 나눈다.
- **외부 SDK:** `Util`과 `Data`에서 Firebase와 Amplitude를 떼어 `Vendor`로 옮긴다.
- **공개 범위:** 다른 모듈이 쓰는 것에만 `public`을 붙인다.
- **리소스:** 모듈로 옮긴 리소스는 그 모듈의 번들에서 찾는다.
- **테스트:** 단위 테스트를 타깃 4개로 나눈다. 지금 확인하는 내용은 하나도 빼지 않는다.
- **배포 확인:** main PR CI가 배포와 같은 방법으로 서명하고 내보낸다.
- **린트:** 컴파일러가 막는 규칙은 지운다. 남는 규칙은 새 구조에서도 걸리게 고친다.
- **문서:** 명령, 경로, 레이어 규칙을 새 구조에 맞게 고친다.
- **측정:** 시작 전, 1차 뒤, 2차 뒤에 같은 방법으로 재서 기록한다.
- **하지 않는 것:** 동작을 바꾸는 수정, 모듈과 상관없는 리팩터링, 위젯 타깃 추가, 저장소를 App Group으로 옮기는 일

## 설계 (Design)

### 최종 구조

```
Danogotchi (앱 타깃, 폴더 App)   시작, 의존성 조립, 문구·글꼴·아이콘
├ FeatureMain
│  ├ FeatureStudyStats ┐
│  ├ FeatureLibrary    ├ 함께 쓰는 것: FeatureSupport, DesignSystem, Domain, Util
│  ├ FeatureQuiz       │ 네 묶음은 서로 의존하지 않는다
│  └ FeatureSetup      ┘
├ Data ─ Core ─ Util             저장소 구현
├ Vendor                         Firebase·Amplitude를 쓰는 구현
└ DomainTesting                  Mock, Fake, 예시 값 (DEBUG에서만 내용이 있음)
```

| 모듈 | 담는 것 | 의존하는 모듈 | 외부 패키지 |
|---|---|---|---|
| `Domain` | 엔티티, 유스케이스, 프로토콜 | 없음 | 없음 |
| `Util` | 로그와 공용 도구 | 없음 | 없음 |
| `Core` | 네트워크와 저장소의 바탕 | `Util` | 없음 |
| `Data` | 저장소 구현(Firestore 제외), Core Data 모델 | `Domain`, `Core`, `Util` | 없음 |
| `DesignSystem` | 토큰, 색, 스프라이트, 공용 화면 부품 | `Domain`, `Util` | 없음 |
| `Vendor` | Crashlytics·Amplitude 전송, Firestore 저장소와 DTO 2개 | `Domain`, `Util` | FirebaseCrashlytics, FirebaseFirestore, AmplitudeSwift |
| `DomainTesting` | Mock, Fake, 예시 값 | `Domain` | ConcurrencyExtras, IssueReporting |
| `FeatureSupport` | Alert, Navigation | 없음 | TCA |
| `FeatureStudyStats` | StudyStats, StudyStatsDetail, StudyStatsWordList, Calendar, CalendarDetail | 아래 공통 | TCA |
| `FeatureLibrary` | Library, VocabBookDetail, AddVocab | 아래 공통 | TCA |
| `FeatureQuiz` | Quiz, CompleteQuiz | 아래 공통 | TCA |
| `FeatureSetup` | Onboarding, EggSelection, Setting, PhotoTheme, SearchTheme | 아래 공통 | TCA |
| `FeatureMain` | App, Main, Pet, ExploreVocab | 아래 공통, 위의 네 묶음 | TCA |

- **Feature 묶음의 공통 의존:** `FeatureSupport`, `DesignSystem`, `Domain`, `Util`. `DomainTesting`은 `#Preview`에서만 쓴다.
- **intent와 다른 점 3개**
  - 위젯은 `Domain`과 `Data`에 더해 `Core`도 쓴다. 저장소를 여는 `CoreDataStack`이 `Core`에 있다.
  - `DomainTesting`은 외부 패키지 2개를 쓴다. 지금의 `Testing`도 쓰고 있다.
  - `Alert`와 `Navigation`은 메인 묶음이 아니라 `FeatureSupport`에 둔다. 메인에 두면 나머지 네 묶음이 메인에 의존하게 된다.
- 1차에서는 Feature 6개가 `Feature` 모듈 하나다.

### Tuist 설정

- **파일:** `Project.swift`(모듈과 스킴), `Tuist.swift`, `Tuist/ProjectDescriptionHelpers/`(빌드 설정 값), `mise.toml`(Tuist 4.220.3)
- **모듈:** static framework로 만들고 폴더를 통째로 넣는다(`buildableFolders`). 파일을 더하거나 지우거나 이름을 바꿔도 다시 생성하지 않는다.
  - 리소스가 있는 `DesignSystem`과 `Data`는 바로 아래 폴더를 하나씩 적는다. 통째로 넣으면 Tuist가 모든 Swift 파일의 이름을 프로젝트에 적어, 파일을 지우거나 이름을 바꿀 때마다 빌드가 실패한다.
  - 모델이 함께 있는 `Data/Local`은 나눠 적어도 이 문제가 남는다. 모델 파일을 옮기지 않으려고 예외로 둔다.
- **빌드 설정:** 지금 프로젝트의 값을 그대로 옮긴다. Tuist 기본값은 쓰지 않는다. 바꾸는 값은 네 가지다.

  | 설정 | 대상 | 이유 |
  |---|---|---|
  | `DIAGNOSE_MISSING_TARGET_DEPENDENCIES = YES_ERROR` | 모든 모듈, 앱 | 선언하지 않은 모듈을 import하면 빌드가 실패한다. 기본값은 경고만 낸다 |
  | `APPLICATION_EXTENSION_API_ONLY = YES` | `Domain`, `Util`, `Core`, `Data` | 위젯에서 쓸 수 없는 API가 들어오면 빌드가 실패한다 |
  | `ASSETCATALOG_COMPILER_GENERATE_ASSET_SYMBOLS = NO` | `DesignSystem` | Xcode가 만드는 색 심볼은 앱 번들을 찾아 색이 투명해진다. 꺼 두면 잘못 썼을 때 컴파일 오류가 난다("리소스와 번들") |
  | `STRING_CATALOG_GENERATE_SYMBOLS = NO` | 앱 | 문구를 손으로 관리하게 바꾸면 켜 둔 채로는 빌드가 실패한다 |

- **외부 패키지:** Xcode 기본 방식(`Project.packages`)으로 연결한다. 버전과 TCA trait은 지금과 같다. SwiftLint 빌드 플러그인도 모든 타깃에 그대로 붙인다.
  - 직접 연결하는 패키지는 4개에서 6개가 된다. `DomainTesting`이 쓰는 `swift-concurrency-extras`와 `swift-issue-reporting`을 더한다. 둘 다 이미 간접으로 쓰고 있어 고정된 버전은 그대로다.
- **리소스 코드 자동 생성:** 색과 이미지만 켠다(`resourceSynthesizers: [.assets()]`). `DesignSystem`의 색을 이 코드로 찾는다. 글꼴과 문구는 지금 방식을 그대로 쓴다.
- **실행 스크립트:** 앱 타깃의 2개(Firebase 설정 복사, Crashlytics의 dSYM 업로드)를 내용, 입력과 출력, 순서까지 그대로 옮긴다.
- **Git:** `Danogotchi.xcodeproj`, `Danogotchi.xcworkspace`, `Derived/`는 커밋하지 않는다. 패키지 버전을 고정하는 `.package.resolved`는 커밋한다.
- **명령:** 모두 `-workspace Danogotchi.xcworkspace`로 바꾼다. 패키지 버전 고정이 workspace에만 적용되고, `-project`를 섞으면 DerivedData 폴더가 두 개 생긴다.

### 프로젝트를 생성하는 때

명령은 `mise exec -- tuist generate --no-open` 하나다. `Secret/`이 먼저 있어야 한다. 빌드 설정 파일(`Secrets.xcconfig`)이 없으면 생성이 실패한다.

| 때 | 실행 |
|---|---|
| 새 worktree를 만들었을 때 | 로컬 훅이 `Secret/`을 복사한 뒤 실행한다. 훅이 없으면 직접 실행한다 |
| `Project.swift`나 `Tuist/`가 바뀌었을 때 | 직접 |
| `DesignSystem`에 색을 더하거나 색 이름을 바꿨을 때 | 직접. 다시 생성하지 않으면 `AppColor.swift`에서 컴파일 오류가 난다 |
| `Data/Local`의 Swift 파일을 지우거나 이름을 바꿨을 때 | 직접. 다시 생성하지 않으면 "Build input file cannot be found"로 빌드가 실패한다 |
| `DesignSystem`이나 `Data` 바로 아래에 새 폴더를 만들었을 때 | `Project.swift`에 적고 직접. 빠뜨리면 타깃 밖 파일 검사가 실패한다 |
| 리소스가 없던 모듈에 첫 리소스를 넣었을 때 | 직접. 다시 생성하지 않으면 빌드는 되지만 앱에 파일이 들어가지 않는다 |
| `main`에서 `develop/v2.7.0`으로 돌아왔을 때 | 직접. v2.7.0을 출시하기 전까지 `main`에는 지금의 프로젝트가 있어서, 브랜치를 바꾸면 생성한 프로젝트가 사라진다 |
| CI와 배포 | `packages` 액션 |

### 폴더

- 폴더 이름과 모듈 이름을 같게 한다. `Danogotchi/Testing`은 `Danogotchi/DomainTesting`으로 바꾸고, `Danogotchi/Vendor`를 새로 만든다.
- 2차에서 화면 폴더를 모듈 폴더 아래로 옮긴다. 예: `Danogotchi/Feature/FeatureLibrary/AddVocab`. 새 화면 폴더를 `Project.swift`에 적지 않아도 된다.
- 테스트는 3번 PR에서 한 번에 `DanogotchiTests/{App,Domain,Data,Feature,Support}`로 나눈다. `Fixtures`는 `Support/Base`로 옮긴다. 아직 모듈로 떼지 않은 코드의 테스트 폴더는 `DanogotchiTests` 타깃이 컴파일한다.
- 타깃에 넣은 폴더 밖에 둔 Swift 파일은 오류 없이 빌드에서 빠진다. CI가 이런 파일을 찾는다("CI와 배포").
- `Info.plist`, entitlements 3개, `Secret/`은 지금 위치에 둔다.

### 공개 범위

- `internal`을 기본으로 두고, 다른 모듈에서 쓸 때 컴파일 오류가 나는 것에만 `public`을 붙인다.
- `public` struct와 enum에는 `Sendable`을 직접 적는다. 컴파일러는 `internal` 타입에만 자동으로 붙여 준다.
- 다른 모듈에서 만드는 struct에는 `public init`을 직접 쓴다.
- **Feature에서 공개하는 것**
  - `AppView`. `AppFeature`는 공개하지 않는다.
    - 지금은 `AppDelegate`가 `AppFeature`로 Store를 만든다. Store를 `AppView`의 `init()`에서 만들고, `AppDelegate`는 `AppView` 하나를 만들어 갖고 있게 바꾼다.
    - 이유: TCA에서는 부모의 `Action`이 자식의 `Action`을 담는다. `AppFeature`를 공개하면 안쪽 화면이 모두 딸려 나와, 1차에서 공개할 타입이 33개에서 122개로 늘어난다(`Feature` 전체 217개).
  - `StudyStatsFlowFeature`와 `StudyStatsFlowView`. `App`의 UI 테스트용 시작 화면이 직접 띄운다.
  - Client 13개. `App/DI`가 live 값을 넣는다.
  - 2차에서 `FeatureMain`이 띄우는 흐름의 Reducer와 View. 흐름을 공개하면 안쪽 화면의 State와 Action도 공개된다. 모두 더해 약 108개다.
- 앱 코드에는 `@testable import`를 쓰지 않는다. 테스트에서만 쓴다.

### 외부 SDK 분리

- **`Util`:** `CrashReporter`와 `AnalyticsReporter`의 API는 그대로 둔다. SDK를 부르던 줄만 프로토콜(`CrashReportSending`, `AnalyticsSending`) 호출로 바꾼다.
  - 민감 정보를 지우는 `sanitized`와 기록 여부를 정하는 `shouldRecord`도 `Util`에 남는다. `Vendor`에는 지운 뒤의 오류만 넘어간다.
- **`Vendor`:** `CrashlyticsSender`, `AmplitudeSender`, `DefaultRemoteVocabBookRepository`, `TopicDTO`, `TopicVocabsDTO`
- **`App`:** `AppDelegate`가 `FirebaseApp.configure()` 바로 뒤에 Crashlytics 전송을 연결한다. Amplitude는 지금처럼 테스트 실행이 아닐 때만 연결한다. `CrashReportPolicy`는 `App`에 남는다.
- **연결 누락 확인:** Crashlytics는 `VendorConnectionTests`로, Amplitude는 Debug 앱의 실행 로그로 확인한다.

### 리소스와 번들

| 리소스 | 지금 | 나눈 뒤 | 찾는 곳 |
|---|---|---|---|
| 색 28개 | `App` | `DesignSystem` | `DesignSystem` 번들 |
| 시작 화면 배경색 | `App` | `App`에도 같은 색을 하나 둔다 | 앱 번들(`UILaunchScreen`) |
| 스프라이트 | `DesignSystem` | 그대로 | 앱 번들 → `DesignSystem` 번들 |
| 문구, 글꼴, 아이콘, 단어장 이미지 | `App` | 그대로 | 앱 번들 |
| Core Data 모델 | `Data` | 그대로 | `Data` 번들 |

- **색:** Xcode가 만드는 색 심볼(`ColorResource`)은 static 모듈에서 앱 번들을 찾는다. 그대로 두면 색이 모두 투명해진다. Tuist가 만드는 코드(`DesignSystemAsset.coral.swiftUIColor`)는 모듈 번들을 찾는다.
  - 바꿀 파일은 `AppColor.swift` 하나(28줄)다. 토큰의 이름과 쓰는 방법은 그대로다.
  - `AppColorTests`로 색 토큰을 모두 확인한다.
- **저장소:** 이름 `Model`을 그대로 넘겨 저장 파일의 위치와 이름을 유지한다. 모델 파일은 옮기거나 고치지 않는다.
  - 모델을 찾는 코드는 두 곳이다. `CoreDataStack`에는 `Data` 번들에서 읽은 모델을 넘기고, 옛 저장소를 옮기는 `StudyStatsMigration`도 `Data` 번들에서 찾게 고친다.
  - `StudyStatsMigration`을 빠뜨리면 옛 모델의 저장소를 가진 사용자만 DB 준비가 실패한다. `StudyStatsMigrationTests`가 옛 모델의 저장소로 확인한다.
- **문구:** `Localizable.xcstrings`의 문구 219개를 직접 관리(`manual`)로 바꾼다. 자동 상태로 두면 Xcode가 다른 모듈에서 쓰는 문구를 쓰지 않는 것으로 본다. 시험에서 217개가 그렇게 표시되고, 번역이 없는 2개는 지워졌다.
  - `Domain`에도 문구가 4개 있어, 모듈을 떼기 전인 2번 PR에서 바꾼다.
  - 새 문구는 지금 규칙대로 일본어 번역과 함께 직접 넣는다.
  - 빠진 문구는 `scripts/missing-strings.sh`로 찾는다. 빌드할 때 나온 문구 자료(`.stringsdata`)를 카탈로그 사본에 `xcstringstool sync`로 합치고, 새로 생긴 키를 출력한다. 지금 코드에서는 Preview와 DEBUG용 9개, 빈 문자열 1개가 늘 나온다. 그 밖의 키가 나오면 빠진 문구다.
- **위젯:** `Data` 번들은 40KB, `DesignSystem` 번들은 18MB다. 위젯이 `DesignSystem`을 쓰지 않으면 스프라이트는 따라가지 않는다.

### 테스트

| 타깃 | 확인하는 것 | 앱 실행 | 테스트 파일 |
|---|---|---|---|
| `DomainTests` | 엔티티, 유스케이스 | 안 함 | 27개 |
| `DataTests` | `Data`, `Core`, `Util` | 안 함 | 25개 |
| `FeatureTests` | Reducer, 화면 계산, `DesignSystem` | 안 함 | 32개와 `AppColorTests` |
| `DanogotchiTests` | 앱 조립, Firebase나 앱 설정값이 필요한 것, Live | 함 | 17개와 `VendorConnectionTests` |

- 테스트 이름과 검증 내용은 바꾸지 않는다. 바뀐 API에 맞춰 준비 코드와 실패 메시지만 고친다. 시험판에서는 테스트 파일 101개 중 5개를 한 줄씩 고쳤다.
  - 부르는 API가 달라진 테스트는 막는 코드를 일부러 지워 실패하는지 확인한다. 시험판의 `emptyAPIKeyLeavesReporterUnconfigured`는 만든 값을 확인하지 않아, 빈 키를 막는 코드를 지워도 실패하지 않는다. `AmplitudeSender(apiKey: "", …)`가 `nil`인지 확인하게 고친다.
- 테스트 도우미는 모듈로 만들지 않는다. `DanogotchiTests/Support`의 폴더를 필요한 타깃이 함께 컴파일한다.
- 테스트 플랜 4개는 그대로 쓴다. Unit과 Integration을 태그로 거르는 방식도 같다. 단위 테스트를 돌리는 플랜 3개에 새 타깃을 모두 넣는다.
- 스킴 `Domain`, `Data`, `Feature`를 더한다. 언어와 지역은 테스트 플랜과 같은 한국어·대한민국이다.
  - 예: `xcodebuild -workspace Danogotchi.xcworkspace -scheme Domain … test -only-testing:DomainTests/PetTests`

### CI와 배포

- **`setup` 액션:** mise로 Tuist를 설치한다.
- **`packages` 액션:** 캐시를 복원한 뒤 프로젝트를 생성한다. 패키지도 이때 받는다.
  - 캐시 키의 앞부분을 바꾼다. 패키지 버전 고정 파일의 내용이 지금과 같아서, 그대로 두면 옛 폴더의 캐시가 복원되고 새 캐시는 저장되지 않는다.
- **`compilation-cache` 액션:** 캐시 키를 `Project.swift`, `Tuist.swift`, `Tuist/`, `.package.resolved`로 만든다.
- **`test` job:** 검사 2개를 더한다.
  - 쓰지 않는 모듈 의존을 `tuist inspect dependencies --only redundant`로 찾는다. 1초가 걸리지 않는다. 외부 패키지는 찾지 못하므로 PR에서 모듈 표와 맞춰 본다.
  - 타깃에 넣은 폴더 밖에 있는 Swift 파일을 찾으면 실패한다. 파일 경로를 폴더 목록과 비교한다.
- **`boot-simulator.sh`:** `DanogotchiTests/Fixtures`의 사진을 경로로 직접 쓴다. 폴더를 옮기는 3번 PR에서 함께 고친다. 빠뜨리면 필수 체크 `test`가 실패한다.
- **배포(`release.yml`, `Fastfile`):** `packages` 액션을 더하고 workspace로 빌드한다.
- **배포 확인:** main PR의 `release-build` job을 fastlane으로 바꾼다.
  - 인증서를 읽기 전용으로 받아 서명하고 `.ipa`로 내보낸다. 빌드 단계는 배포와 같은 코드를 함께 쓴다.
  - 내보낸 앱의 버전이 넘긴 값과 같은지, dSYM을 올리는 도구가 있는지 확인한다. 업로드는 하지 않는다.
  - 서명용 비밀값(`MATCH_*`)은 이 job에만 넘긴다. App Store Connect 키는 넘기지 않는다.
- job 이름은 바꾸지 않는다. 필수 체크가 이름으로 연결되어 있다. develop은 `format`과 `test`, `main`은 `test`다.

### 린트

사용자 정의 규칙은 71개다. 지금 설정을 그대로 두면 20개가 오류 없이 검사를 멈춘다. 같은 위반 코드를 지금 위치와 새 위치에 두고 확인했다.

| 할 일 | 규칙 |
|---|---|
| 지운다. 컴파일러가 막는다 | `presentation_types_below`, `design_tokens_below`, `util_types_in_domain`, `app_types_outside_app` |
| 컴파일러가 막지 못하는 부분만 남긴다 | `data_types_outside_data`(`*Entity`는 Core Data 타입에만 쓰는 이름), `core_types_in_presentation`(`Domain`, `Util`, `DomainTesting`에서 `NSManagedObject`와 `NSManagedObjectContext` 금지) |
| 경로를 고친다: Feature 폴더가 한 단계 깊어짐 | `Reducer/` 폴더를 보는 `tca_*` 9개, `swiftui_available_in_view`, 예외 경로가 있는 `uikit_in_presentation`과 `swiftui_system_color` |
| 경로를 고친다: 테스트를 폴더로 나눔 | `unit_test_real_repository`, `integration_test_tag`, `live_test_gate`, `unit_test_xctest` |
| 경로를 고친다: `Testing` 이름 변경 | `test_double_crash`, `testing_debug_only`, `testing_import`(`Domain` import도 허용), `test_double_location` |
| 대상에 `Vendor`를 더한다 | `unsanitized_error_log`, `data_mapper_naming`, `presentation_lib_below` |
| `public`이 붙은 선언도 검사하게 한다 | `testing_debug_only`, `observable_main_actor`, `tca_delegate_conformance` |
| 끈다 | `incompatible_concurrency_annotation`. `public` 함수에 `@preconcurrency`를 붙이라고 경고하는데, 이 저장소는 그것을 금지한다 |
| 새로 만든다 | 앱 코드의 `@testable import` 금지. Debug에서는 빌드되고 Release에서만 실패해 늦게 드러난다 |

- 나머지 의존 방향 규칙은 남긴다. 예를 들어 `Feature`는 `Domain`의 저장소 프로토콜을 import할 수 있어서, 쓰지 못하게 하는 것은 `repository_outside_domain_data`만 할 수 있다.
- 고친 규칙마다 어기는 코드를 새 위치에 넣어 걸리는지 확인하고, 결과를 PR에 적는다.
- SwiftLint와 SwiftFormat에서 생성물 폴더 `Derived`를 뺀다.

### 문서

| 문서 | 바꿀 내용 |
|---|---|
| `CLAUDE.md` | 빌드·테스트 명령, 생성 명령과 실행할 때, 빠진 문구를 찾는 명령, 레이어 표(`Vendor`, `DomainTesting`, Feature 묶음), 린트 목록에 타입을 넣으라는 규칙 삭제, `project.pbxproj` 규칙, 태그 전 확인에 `release-build` 추가 |
| `docs/rules/architecture-rules.md` | P1(컴파일러가 막는 부분), P2와 P5의 예외(`Vendor`의 Firestore 저장소와 DTO), A8의 `Alert`·`Navigation` 경로, D10의 경로와 조건, 린트 표, "보류" 절 삭제 |
| `docs/rules/tca-rules.md` | 8-1에서 trait을 켜는 위치, 10절의 "모듈 단위" |
| `docs/rules/swiftui-style.md` | Preview 예시 값의 경로 |
| `docs/rules/test-types.md` | 타깃, 위치, 명령, `release-build`가 확인하는 것 |
| `DanogotchiTests/Fixtures/ImagePipeline/image-pipeline-fixtures.md` | 측정 명령의 `-project`와 테스트 타깃 이름 |
| `.claude/rules/core-data.md` | `testModel`의 위치 |

architecture-rules의 보류 항목은 이렇게 정한다.

- **채택:** 레이어 모듈과 Feature 흐름 묶음, `Domain`을 공용 모듈로 두기, 의존 방향을 매니페스트로 강제, D10(`#if DEBUG`) 유지
- **채택하지 않음:** Feature별 Interface·Example과 scaffold 템플릿, Preview 플래그, DI 전용 모듈

### 작업 순서

| PR | 대상 | 내용 | 이 PR에서 확인할 것 |
|---|---|---|---|
| 0 | `main` | 지금 프로젝트로 배포 확인을 `release-build`에 넣는다. 머지한 뒤 `develop/v2.7.0`에 합친다 | A11 |
| 1 | `develop/v2.7.0` | Tuist로 바꾼다. 타깃은 지금처럼 앱, 단위 테스트, UI 테스트 3개다. CI, 배포, 명령을 바꾼다 | 앱의 빌드 설정과 빌드 단계(실행 스크립트 2개)가 의도한 것만 달라진다. A6, A10, 배포 미리 보기 |
| 2 | 〃 | 외부 SDK를 `Vendor` 폴더로 떼고, `CoreDataStack`이 모델을 받게 한다. 문구를 직접 관리(`manual`)로 바꾼다 | A13, A14, 빠진 문구 없음 |
| 3 | 〃 | `Domain`, `Util`, `DomainTesting`, `DomainTests`. 테스트 폴더를 나누고 타깃 밖 파일 검사를 넣는다 | A4, A5 |
| 4 | 〃 | `Core`, `Data`, `Vendor`, `DataTests`. `StudyStatsMigration`이 `Data` 번들에서 모델을 찾게 한다 | A1, A9 |
| 5 | 〃 | `DesignSystem` | A3, Preview 14개, 배포 미리 보기 |
| 6 | 〃 | `Feature`, `FeatureTests`. 의존 방향 린트 규칙 4개를 지우고 2개를 줄인다. **1차 끝** | A7(`FeatureLibrary` 대신 `Feature`로), Preview 32개, 시간 측정 |
| 7 | 〃 | `Feature`를 6개로 나눈다. 기록 문서를 쓴다. **2차 끝** | A7, A8, A14, Preview 32개, 시간 측정, 배포 미리 보기 |

- PR마다 앱이 동작하고 배포할 수 있는 상태를 유지한다. PR마다 UI 테스트 전체를 한 번 돌린다(A2). A12는 v2.7.0을 배포할 때 확인한다.
- **배포 미리 보기:** PR을 합친 뒤 `develop/v2.7.0`에서 `main`으로 초안 PR을 올려 `release-build`를 돌리고, 끝나면 닫는다. 열어 두면 develop에 합칠 때마다 main PR CI 전체가 다시 돈다.
  - 1번은 Tuist로 바꾼 직후, 5번은 리소스 번들이 모두 생긴 때, 7번은 최종 구조라서 본다.
- 린트와 문서는 어긋나게 만든 PR에서 함께 고친다.
- 문제가 생기면 고쳐서 새 PR을 올린다. 되돌려야 하면 마지막 PR부터 차례로 되돌린다. 뒤 PR이 앞 PR의 모듈 위에 쌓여서, 중간 하나만 되돌리면 충돌한다. 저장 형식을 바꾸지 않으므로 데이터는 그대로다. 옛 프로젝트를 함께 두지 않는다.

### 측정과 비교 자료

- 스크립트(`scripts/measure-build.py`)로 시작 전, 1차 뒤, 2차 뒤에 같은 컴퓨터에서 잰다. 경우마다 3번 재서 중앙값을 쓴다.
- CI는 러너마다 시간이 달라 한 번 잰 값으로 판단하지 않는다. 최근 develop PR의 `test` job은 18분 50초~31분 5초였다.
  - 1번 PR을 시작하기 전의 develop PR 실행 하나를 기준으로 정한다. 1차와 2차가 끝나면 그 실행과 마지막 PR의 실행을 같은 날 번갈아 5번씩 다시 돌린다.
  - 컴파일 캐시가 복원된 실행만 센다. 캐시는 7일 동안 쓰지 않으면 지워진다. 지워졌으면 그 커밋의 develop push 실행을 먼저 다시 돌려 채운다.
  - 중앙값으로 비교하고 가장 짧은 값과 긴 값을 함께 적는다.
  - GitHub은 30일이 지난 실행을 다시 돌려 주지 않는다. 기준 실행이 그보다 오래되면 같은 커밋으로 새로 돌린다.
- `docs/records/app-modularization.md`에 아래 항목을 남긴다.

  | 항목 | 지금 |
  |---|---|
  | 한 줄 고치고 테스트 하나 돌리기: `Domain`, `Data`, `Feature` | 19.0초, 18.6초, 18.8초 |
  | 한 줄 고치고 앱 빌드, 앱만 클린 빌드 | 14.3~15.6초, 16.3초 |
  | CI `test` job(develop PR) | 27분 26초([기록](../../records/ci-speed.md), 3번 중앙값). 기준 실행을 5번 다시 돌린 값으로 바꾼다 |
  | 모듈 수 | 1 |
  | `public` 선언 수 | 0 |
  | Release 앱 크기 | 93,096KB |
  | 레이어 의존 방향을 검사하는 린트 규칙(P1) | 7개 |
  | 테스트 수: Unit, Integration, UI | 442개, 92개, 43개 |

### 디자인

- 해당 없음. 화면을 바꾸지 않는다.

## 적용한 제약과 정책 (Constraints applied)

- **동작과 데이터:** 기능의 동작, 화면의 모습, Core Data 모델과 저장 파일의 위치를 바꾸지 않는다.
- **개인정보:** 오류에서 민감 정보를 지우는 일은 SDK로 넘기기 전에 `Util`에서 한다. 분석 이벤트의 이름과 속성은 그대로다.
- **비밀값:** `Secret/`은 지금처럼 Git에 없고 Claude는 읽거나 복사하지 않는다. CI는 `APP_SECRETS`로 복원한다.
- **현지화:** 문구의 키와 번역을 바꾸지 않는다.
- **동시성:** Swift 6 언어 모드를 유지한다. `@unchecked Sendable`이나 `@preconcurrency`로 오류를 피하지 않는다.
- **도구:** 최소 iOS 17.0, 로컬 Xcode 27.3, CI Xcode 27.2
- **편의:** 파일을 더할 때 프로젝트 파일을 고치지 않는다. `DesignSystem`과 `Data` 바로 아래에 새 폴더를 만들 때만 `Project.swift`에 적는다.

## 경계 (Boundaries)

- ✅ Always:
  - `develop/v2.7.0`에서 브랜치를 만들어 PR 단위로 작업한다. 0번 PR만 `main`에서 만든다.
  - PR 전에 iOS 27.2와 26.5에서 Unit과 Integration을, iOS 27.2에서 UI 테스트 전체를 돌린다(재시도 1회).
  - 화면을 앱에서 직접 열어 색, 문구, 이미지를 확인한다.
  - 파일은 `git mv`로 옮기고, 옮기면서 내용을 고치지 않는다. import와 접근 수준은 예외다.
- ⚠️ Ask first:
  - 모듈 목록, 의존 방향, static 연결을 바꿔야 할 때
  - 테스트의 검증 내용을 바꿔야 할 때
  - 이 문서에 적지 않은 외부 패키지를 더하거나 버전을 올릴 때
  - 사용자 컴퓨터의 설정을 바꿀 때: mise 설치, 로컬 훅, `.mobilebuildmcp/config.yaml`
  - GitHub 설정을 바꿀 때: 필수 체크, 비밀값
  - 배포 확인용으로 `develop/v2.7.0`에서 `main`으로 초안 PR을 올릴 때
  - 이 문서에 적지 않은 `CLAUDE.md` 규칙을 고칠 때
- 🚫 Never:
  - Core Data 모델을 고치거나 저장 파일의 이름을 바꾼다.
  - `Danogotchi/App/Secret/`을 읽거나 복사한다.
  - PR을 머지하거나 `v*` 태그를 push한다.
  - 기존 UI 테스트의 순서와 검증 내용을 바꾼다.
  - 앱 코드에 `@testable import`나 `@_exported import`를 쓴다.

## 성공 기준 (Success criteria)

- **고치고 테스트하는 시간** (사용자 결정 2026-12-25)

  | 고친 모듈 | 지금 | 목표 | 시험판 |
  |---|---|---|---|
  | `Domain` | 19.0초 | 50% 이하 (9.5초) | 6.7초 |
  | `Data` | 18.6초 | 50% 이하 (9.3초) | 6.9초 |
  | `Feature` | 18.8초 | 70% 이하 (13.2초) | 11.5초 |

  - "지금" 값은 1번 PR을 시작하기 전에 측정 스크립트로 다시 재고, 목표는 그 값에 비율을 곱해 정한다.
- **늘어도 되는 한도:** 앱만 클린 빌드와 CI `test` job은 지금보다 15%까지다. CI는 "측정과 비교 자료"의 방법으로 다시 잰 중앙값끼리 비교한다. 시험판의 클린 빌드는 16.3초에서 17.6초로 8% 늘었다.
- **목표에 못 미치면:** 더 잘게 나누지 않는다. 원인을 기록 문서에 남긴다.
- **의존 방향:** A7의 세 가지 import가 모두 빌드 오류를 낸다. `tuist inspect dependencies --only redundant`와 타깃 밖 파일 검사가 통과한다.
- **위젯:** A9대로 저장소를 열어 펫을 읽는 임시 위젯 타깃이 빌드되고, Firebase·Amplitude·TCA 심볼이 0개다. 임시 타깃은 커밋하지 않는다.
- **공개 범위:** `Danogotchi/`에 `@testable import`가 없다. 앱이 Release로 빌드된다.
- **테스트:** 기존 Unit 442개, Integration 92개, UI 43개가 이름과 개수가 그대로 통과한다. 새 테스트 2종이 통과하고, 색이나 연결을 일부러 빼면 실패한다. 부르는 API가 달라진 테스트도 막는 코드를 지우면 실패한다.
- **린트:** 고친 규칙이 새 위치의 위반 코드를 모두 잡는다.
- **배포:** main PR에서 서명과 내보내기가 되고, v2.7.0 태그가 TestFlight까지 올라간다.
- **비교 자료:** `docs/records/app-modularization.md`에 "측정과 비교 자료"의 항목이 세 시점 모두 있다.

## 우려사항 (Areas of concern)

1. **테스트가 통과해도 화면이 깨질 수 있다(가장 위험).**
   - 시험판에서 단위·통합 테스트 534개가 모두 통과했는데, 색이 투명해져 버튼이 보이지 않고 눌리지도 않았다. UI 테스트만 이 문제를 잡았다.
   - 대응: PR마다 UI 테스트 전체를 돌린다(로컬에서 약 15분). 색은 `AppColorTests`로 지킨다.
2. **색을 더하면 프로젝트를 다시 생성해야 한다.**
   - 색을 찾는 코드를 Tuist가 생성할 때 만들기 때문이다. 잊으면 컴파일 오류가 나므로 조용히 깨지지는 않는다.
   - Xcode의 색 심볼을 다시 켜고 쓰면 색이 투명해진다. 설정으로 꺼 두고, `AppColorTests`로 확인한다.
3. **`public`을 붙일 곳이 많아 PR이 커진다.**
   - `Domain`은 타입 147개 중 144개를 공개해야 한다. `init`을 직접 쓸 struct가 최대 69개, `Sendable`을 적을 타입이 최대 37개다.
   - 빠뜨리면 대부분 컴파일 오류로 드러난다. 시험판은 단어장 묶음과 메인 묶음만 실제 `public`으로 바꿔 확인했다.
4. **CI 시간이 한도(15%)에 가깝게 늘 수 있다.**
   - CI와 비슷한 조건에서 바뀐 코드가 없을 때 빌드가 16% 늘었다. `Feature`만 고치면 16% 줄고, `Domain`의 공개 선언을 고치면 21% 늘었다.
   - 대응: 한도를 넘으면 원인을 기록하고, 줄이는 방법(모듈 캐시, 테스트 타깃 합치기)을 사용자에게 묻는다.
5. **`Domain`의 공개 선언을 고치면 지금보다 느리다.** 앱 빌드가 15.6초에서 19.3초로 는다. 의존하는 모듈을 모두 다시 빌드하기 때문이다. 성공 기준에는 넣지 않고 기록만 한다.
6. **SwiftUI Preview를 확인하지 못했다.**
   - Xcode 화면이 있어야 확인할 수 있다. `#Preview`는 46개다. `DesignSystem`의 14개는 5번 PR에서, `Feature`의 32개는 6번과 7번 PR에서 확인한다.
   - 대응: 깨지면 Debug 빌드만 dynamic으로 바꿀지 사용자에게 묻는다. 문구와 글꼴이 앱에 있으므로 Preview는 앱 스킴으로 본다.
7. **배포 문제를 늦게 알 수 있다.**
   - 확인이 main PR에서만 돌기 때문에(사용자 결정) develop에 합친 뒤에야 드러난다.
   - 대응: 1번, 5번, 7번 PR을 합친 뒤 초안 PR로 미리 본다("작업 순서"의 배포 미리 보기).
   - `release-build`는 필수 체크가 아니라서 실패해도 머지할 수 있다. 필수로 만들지는 사용자가 정한다.
   - 업로드한 뒤 App Store가 하는 검사는 확인하지 못한다. 걸리면 고친 뒤 `v2.7.0+1` 태그로 다시 올린다.
8. **main PR이 서명용 비밀값을 읽을 수 있게 된다.** 같은 저장소의 브랜치에서 올린 PR만 해당한다. 포크에서 올린 PR에는 비밀값이 넘어가지 않는다.
9. **Amplitude 연결은 자동으로 확인하지 못한다.** 테스트에서는 이벤트를 보내지 않으려고 연결하지 않는다. 2번과 7번 PR에서 실행 로그로 확인한다.
10. **새 문구가 카탈로그에 자동으로 들어가지 않는다.** 빠뜨리면 일본어 화면에 한국어가 나온다. 문구를 더한 PR에서는 `scripts/missing-strings.sh`를 돌린다. CI에서는 돌리지 않는다.
11. **v2.7.0을 출시하기 전까지 `main`과 `develop/v2.7.0`의 프로젝트가 다르다.**
    - 브랜치를 바꾸면 프로젝트를 다시 생성해야 한다.
    - `main` 핫픽스가 `project.pbxproj`를 고치면 develop에 합칠 때 충돌한다. 파일 삭제 쪽을 고르고, 바뀐 설정은 `Project.swift`에 옮긴다.
    - 핫픽스가 더한 새 파일은 충돌 없이 옛 위치에 합쳐진다. 새 폴더로 옮긴다. 빠뜨리면 타깃 밖 파일 검사가 실패한다.
12. **크래시가 새 이슈로 묶일 수 있다.** 크래시 위치에 모듈 이름이 들어가기 때문이다. 직접 기록하는 오류는 이름을 문자열로 정해 두어 그대로 묶인다.
13. **다른 작업과 충돌한다.** 거의 모든 파일의 import와 접근 수준이 바뀐다. 모듈화를 끝낸 뒤 v2.7.0의 다른 기능을 시작하는 것을 전제로 한다.
14. **Tuist에 기댄다.** 새 Xcode를 쓰려면 Tuist가 지원할 때까지 기다려야 할 수 있다. 그만 쓰려면 생성된 프로젝트와 `Derived/`(색과 번들을 찾는 코드)를 커밋하면 된다.
15. **모듈 이름 `Data`가 Foundation의 `Data`와 같다.** 시험판은 문제없이 빌드됐다. 구분되지 않는 곳이 나오면 이름을 바꿀지 묻는다.

## 기각한 대안 (Rejected alternatives)

- **구조**
  - **Feature마다 Interface를 두는 구조(TMA):** TCA에서는 부모가 자식의 구체 타입을 알아야 해서 숨길 수 있는 것이 적다. 모듈 수만 는다.
  - **레이어로만 나누기:** `Feature` 하나에 앱 코드의 절반이 남는다. 화면을 고칠 때 앱 빌드 시간이 거의 줄지 않는다(14.5초 → 14.1초).
  - **화면마다 나누기:** `StudyStats`와 `Calendar`처럼 서로 참조하는 화면은 순환이 생긴다.
  - **SPM 로컬 패키지만 사용:** 앱 타깃, 스킴, 실행 스크립트는 여전히 Xcode 프로젝트에 남는다. 위젯 타깃을 더할 때도 프로젝트를 손으로 고쳐야 한다.
  - **처음부터 dynamic:** 앱을 켤 때 불러올 프레임워크가 는다. Preview가 깨질 때만 Debug에서 검토한다.
  - **`Data`에 위젯용 진입점을 두어 `Core`를 감추기:** 위젯이 아직 없어 어떤 API가 필요한지 모른다. 위젯 intent에서 정한다.
- **공개 범위**
  - **`AppFeature`를 그대로 공개:** 1차에서 공개할 타입이 약 4배가 된다.
  - **`package` 접근 수준:** 모든 모듈이 같은 묶음에 속하므로 `public`과 차이가 없다.
- **리소스**
  - **컴파일 조건 `SWIFT_PACKAGE`로 색 찾기:** 시험판에서 UI 테스트까지 통과했다. 하지만 Swift 패키지용 조건을 빌려 쓰는 것이라 Xcode가 바뀌면 깨질 수 있다. Tuist의 코드 생성은 문서에 있는 기능이다.
  - **색을 이름 문자열로 찾기:** 이름을 잘못 적어도 컴파일러가 알려 주지 않는다.
  - **`DesignSystem`만 dynamic:** `Domain`과 `Util`이 앱과 `DesignSystem`에 한 벌씩 들어가 상태가 둘로 나뉠 수 있다.
  - **모듈마다 문구 카탈로그:** 문구를 찾는 132곳에 번들을 넘겨야 하고, 번역이 여러 파일로 흩어진다.
- **프로젝트 생성**
  - **생성한 `project.pbxproj`를 계속 커밋:** `Project.swift`와 같은 내용을 두 번 관리하고, 충돌도 그대로 남는다.
  - **옮기는 동안 옛 프로젝트 함께 두기:** 두 프로젝트를 계속 맞춰야 한다. 되돌리기는 Git으로 할 수 있다.
  - **`Tuist/Package.swift`로 패키지 연결:** Tuist 모듈 캐시를 쓸 때 이점이 있는데 지금은 쓰지 않는다. SwiftLint 플러그인은 어차피 Xcode 방식으로 연결해야 한다.
  - **Homebrew로 Tuist 설치:** 버전을 고정하기 어려워 로컬과 CI가 달라질 수 있다.
  - **Preview 플래그로 Mock 격리:** `#if DEBUG`로 이미 걸러진다. 배포할 때 값을 잘못 줄 위험만 는다.
- **테스트**
  - **타깃 하나로 두기:** `Domain`을 고치고 테스트하는 데 14.3초가 걸려 목표(9.5초)에 못 미친다.
  - **타깃 12개로 나누기:** 하나만 돌릴 때는 4개와 비슷하지만(6.5초), Unit 전체 실행이 15초에서 26초로 는다.
- **배포 확인**
  - **배포 워크플로를 손으로 실행하거나 로컬에서 fastlane 실행:** 실행을 잊을 수 있다. main PR마다 자동으로 확인하는 쪽을 골랐다(사용자 결정 2026-12-25).

## intent의 열린 질문 처리 (Open questions)

- **빌드 시간의 기준과 목표** → 확정: 고치고 테스트하는 시간을 기준으로 한다. `Domain`과 `Data`는 절반 이하, `Feature`는 30% 이상 줄면 성공이다(사용자 결정 2026-12-25).
- **증분이 줄어도 클린이 늘면** → 확정: 클린 빌드와 CI는 15%까지 늘어도 된다(사용자 결정 2026-12-25).
- **2차 뒤에도 목표에 못 미치면** → 확정: 더 나누지 않고 원인을 기록한다(사용자 결정 2026-12-25).
- **빌드 캐시** → 다음으로 넘김: Tuist 모듈 캐시는 계정이 필요하다. 지금의 Xcode 컴파일 캐시를 계속 쓰고, 나눈 뒤 CI 시간을 보고 정한다.
- **작업 단위와 순서** → 확정: PR 8개로 나눈다(설계 "작업 순서"). 옛 프로젝트는 함께 두지 않는다. PR 안의 세부 순서는 plan에서 정한다.
- **프로젝트 파일** → 확정: Git에서 뺀다. 생성하는 때는 설계 "프로젝트를 생성하는 때"를 따른다. Tuist는 mise로 설치한다(사용자 결정 2026-12-25).
- **외부 패키지와 SwiftLint** → 확정: Xcode 기본 방식으로 연결하고, SwiftLint는 빌드 플러그인 그대로 둔다.
- **테스트 타깃** → 확정: 4개로 나눈다(사용자 결정 2026-12-25). Unit·Integration·Live를 태그로 구분하는 005의 결정은 그대로다.
- **기능별 예제 앱** → 다음으로 넘김: 특정 화면을 확인하는 데 오래 걸릴 때 만든다.
- **Feature가 함께 쓰는 코드** → 확정: `FeatureSupport`에 `Alert`와 `Navigation`을 둔다.
- **리소스 위치** → 확정: 색은 `DesignSystem`으로 옮기고 Tuist가 만드는 코드로 찾는다. 문구, 글꼴, 아이콘은 `App`에, 스프라이트는 `DesignSystem`에, 모델은 `Data`에 그대로 둔다.
- **크래시·분석 기록** → 확정: Crashlytics는 테스트로, Amplitude는 실행 로그로 확인한다.
- **SwiftUI Preview** → 다음으로 넘김: 5번, 6번, 7번 PR에서 확인한다. 깨지면 사용자에게 묻는다(우려사항 6).
- **린트 규칙** → 확정: 컴파일러가 막는 4개를 지우고, 일부만 막는 2개는 줄여서 남긴다. 선언하지 않은 import는 빌드 설정(`YES_ERROR`)으로 막는다.
- **비교 자료** → 확정: 설계 "측정과 비교 자료"의 항목을 남긴다.

## (추가) 시험 결과

### 조건

- 2026-12-25, `develop/v2.7.0`의 a77f3f5를 저장소 밖에 복사해 만들었다. Tuist 4.220.3, Xcode 27.3, M5 Pro, Debug, iPhone 17(iOS 27.2) 시뮬레이터, `xcodebuild`로 쟀다.
- 접근 수준은 고치지 않고 `@testable import`로 대신했다. 단어장 묶음과 메인 묶음만 따로 실제 `public`으로 바꿔 확인했다.
- 시간은 색을 찾는 방법과 폴더를 적는 방법을 지금 설계로 바꾸기 전에 쟀다.

### 시간 (초, 중앙값)

한 줄을 고치고 테스트 하나를 돌린 시간(2번). 1차는 테스트 타깃을 나누기 전이라 재지 않았다.

| 고친 모듈 | 지금 | 2차, 테스트 타깃 1개 | 2차, 12개 | 2차, 4개(최종안) |
|---|---|---|---|---|
| `Domain` | 18.98 | 14.27 | 6.53 | **6.72** |
| `Data` | 18.60 | 재지 않음 | 6.91 | **6.88** |
| `Feature` | 18.81 | 16.10 | 11.22 | **11.45** |

앱 빌드 시간(3번, 클린은 2번)

| 경우 | 지금 | 1차 | 2차 |
|---|---|---|---|
| 바뀐 것 없음 | 9.08 | 9.53 | 10.14 |
| `Feature` 본문 | 14.47 | 14.11 | 12.24 |
| `Data` 본문 | 14.71 | 10.19 | 10.31 |
| `Domain` 본문 | 14.31 | 9.92 | 10.48 |
| `Domain` 공개 선언 | 15.55 | 15.79 | 19.31 |
| 앱만 클린 | 16.33 | 17.59 | 17.60 |
| 패키지까지 클린 | 53.35 | 47.69 | 재지 않음 |

테스트 전체 실행 시간(빌드 제외)

| 플랜 | 테스트 타깃 1개 | 12개 | 4개(최종안) |
|---|---|---|---|
| Unit 442개 | 11.1 | 26.3 | 15.0 |
| Integration 92개 | 7.1 | 22.0 | 10.6 |

CI와 비슷한 조건의 빌드 시간(빈 DerivedData, 찬 컴파일 캐시, 동시 작업 3개)

| 경우 | 지금 | 최종안 |
|---|---|---|
| 바뀐 것 없음 | 30.6 | 35.4 |
| `Feature` 한 줄 | 48.1 | 40.5 |
| `Domain` 공개 선언 | 53.6 | 64.9 |

### 확인한 것

- UI 테스트 43개 중 42개가 재시도 없이 통과했다. 나머지 1개는 Live라 건너뛰었다. 이때는 색을 `SWIFT_PACKAGE` 조건으로 찾았다.
- 색을 Tuist가 만드는 코드로 찾고 폴더를 나눠 적은 지금 설계로 Unit, Integration, Smoke 5개가 통과했다. 색 토큰 30개도 모두 번들에서 찾았다. UI 테스트 전체는 다시 돌리지 않았다. Xcode의 색 심볼을 끄고 `ColorResource.coral`을 쓰면 빌드가 실패한다.
- `DesignSystem`과 `Data`를 폴더별로 나눠 적으면 파일 이름을 바꾼 뒤 다시 생성하지 않아도 빌드된다. 리소스를 `resources`와 `coreDataModels`로 따로 적는 방식은 Tuist 4.220.3이 비정상 종료했다.
- `scripts/missing-strings.sh`에 쓸 명령은 일부러 뺀 문구 2개를 찾았다. 타깃 밖 파일 검사는 잘못된 경로 3개를 모두 찾았고, 시험판의 파일은 하나도 잘못 잡지 않았다.
- iOS 26.5에서도 Unit과 Integration이 모두 통과했다.
- 지금 구조의 앱에서 만든 펫과 단어가 나눈 앱을 덮어 설치한 뒤에도 그대로 보였다. 일본어 화면의 번역, 글꼴, 아이콘, 색도 정상이다.
- Release 앱 크기는 93,096KB에서 93,036KB로 거의 같다. 새로 생긴 리소스 번들 2개는 외부 패키지의 번들과 형태가 같다.
- `Domain`, `Data`, `Core`에 의존하고 저장소에서 펫을 읽는 위젯이 492KB로 빌드됐다. Firebase·Amplitude·TCA 심볼은 0개다.
- 단어장 묶음은 타입 22개, `public` 40곳을 공개해 일반 import로 빌드됐다. `AppFeature`를 감춘 구성으로 Unit, Integration, Smoke가 통과했다.
- 앱 타깃의 빌드 설정 617개 중 3개만 달라졌다.

### 확인하지 못한 것

- SwiftUI Preview
- `Domain` 등 나머지 모듈의 실제 `public` 전환
- Crashlytics 실행 스크립트, 서명, 내보내기, TestFlight 업로드
- CI 러너에서 걸리는 시간, 실기기 동작

## 승인 (Sign-off)

2026-12-25 Maekiee
