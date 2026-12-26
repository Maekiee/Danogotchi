# Intent: 앱을 모듈로 나누기
Author: Maekiee / Status: approved / Created: 2026-12-25

## 문제 (Problem)

앱 코드가 타깃 하나에 모두 들어 있다. 2026-12-25 `develop/v2.7.0` 기준으로 Swift 362개 파일, 14,514줄이다. 폴더는 `App`, `Feature`, `DesignSystem`, `Domain`, `Data`, `Core`, `Util`, `Testing`으로 나뉘어 있지만 컴파일러에게는 모두 한 덩어리다.

이 상태에서 겪는 문제와 바라는 점은 여섯 가지다. 혼자 개발하는 앱이라 빌드 시간, 의존성 강제, 테스트에서 얻는 효과를 먼저 본다.

- **위젯에서 코드를 다시 쓸 수 없다.** 곧 펫 상태를 보여 주는 위젯을 추가한다. 위젯은 별도 타깃이라 `Domain`과 `Data`만 골라 쓸 방법이 필요하다.
  - 지금은 저장소 코드가 Crashlytics까지 이어진다(`CoreDataStack` → `AppLogger` → `CrashReporter` → `FirebaseCrashlytics`). 그대로 나누면 위젯에도 Firebase가 들어간다.
- **의존 방향을 컴파일러가 막지 못한다.** SwiftLint가 타입 이름과 import를 정규식으로 검사한다. `App`, `Data`, `Core`, `Util`에 타입을 추가할 때마다 `.swiftlint.yml` 목록에도 손으로 넣어야 하고, 빠뜨리면 잡지 못한다.
- **모든 코드가 서로 접근할 수 있다.** 타깃이 하나라 `internal` 타입도 앱 어디서나 쓸 수 있다. 밖에서 써도 되는 것과 내부 구현이 구분되지 않아 의존성이 얽히기 쉽다.
- **변경의 영향 범위를 알기 어렵다.** 내부 구현을 바꿀 때도 어디서 쓰는지 앱 전체를 확인해야 한다.
- **빌드가 느리다.** 코드가 한 타깃에 모여 있어 작은 수정에도 관련 없는 코드까지 다시 컴파일할 수 있다. 테스트도 앱 전체를 빌드해야 돌릴 수 있다.
- **나눈 과정과 전후 차이를 자료로 남겨 비교하고 싶다.**

## 원하는 결과 (Proposed outcome)

- 위젯이 `Domain`과 `Data`를 가져다 쓸 수 있다. 그때 Firebase, Amplitude, TCA는 따라오지 않는다.
- 허용하지 않은 방향으로 의존하면 빌드나 CI가 실패한다. 타입 이름 목록은 컴파일러가 막지 못하는 규칙에만 남는다.
- 모듈 밖에서 쓰는 것만 `public`으로 공개한다. 공개 API가 그대로면 내부 구현을 바꿔도 다른 모듈의 코드를 고치지 않는다.
- 코드를 고치면 바뀐 모듈과 그 영향을 받는 모듈만 다시 빌드한다. 빌드 시간이 전환 전보다 줄어든다. 무엇을 얼마나 줄일지는 열린 질문으로 정한다.
- 앱 전체를 빌드하지 않고 모듈 단위로 테스트할 수 있다.
- 모듈 이름과 의존 관계만 보고 앱 구조를 알 수 있다.
- 사용자가 쓰는 기능의 동작과 모습은 지금과 같다.
- 지금 있는 테스트가 확인하던 내용을 모두 그대로 확인한다.
- CI와 태그 배포가 지금처럼 동작한다.
- 전환 전과 후를 비교할 수 있는 기록이 남는다.

## 영향받는 사용자와 시스템 (Affected users and systems)

앱 사용자에게는 바뀌는 것이 없다. 코드를 고치고 테스트하는 개발자와 Claude, CI, 배포가 영향을 받는다.

### 앱 코드

- **외부 SDK를 쓰는 파일 5개**
  - `Util/CrashReporter.swift`(Crashlytics), `Util/AnalyticsReporter.swift`(Amplitude)
  - `Data/Repositories/DefaultRemoteVocabBookRepository.swift`(Firestore). `TopicDTO`와 `TopicVocabsDTO`는 이 파일만 쓴다.
  - `App/AppDelegate.swift`, `App/CrashReportPolicy.swift`
- **조립:** `App/DI`의 `AppDIContainer`와 `AppDependencies`가 구현을 만들어 Client에 넣는다. 이 방식은 그대로 두지만, 만들 타입이 다른 모듈에 있게 된다.
- **접근 수준:** 모듈 밖에서 쓰는 타입과 `init`에 `public`이 필요하다. `Default...UseCase` 같은 struct는 자동으로 생기는 `init`이 모듈 밖에 공개되지 않는다.
- **Feature:** `StudyStats`가 `Calendar`, `StudyStatsWordList`와 서로 참조한다(`StudyStatsDestination`).
- **리소스와 번들**
  - `SpriteSheetLoader`와 `SpriteSheetManifest`는 `Bundle.main`에서 스프라이트를 찾는다.
  - `CoreDataStack`은 이름만으로 모델을 찾는다.
  - 화면 문구(`Localizable.xcstrings`), 글꼴, 에셋은 `App`에 있다.
- **`Testing`:** 20개 파일이 모두 `#if DEBUG` 안에 있고, `App`의 UI 테스트 지원 코드와 `#Preview`도 쓴다.

### 테스트

- **단위 테스트:** `DanogotchiTests`의 108개 파일이 `@testable import Danogotchi`를 쓰고, 110개 파일이 Apple의 Swift Testing(`import Testing`)을 쓴다.
- **테스트 플랜 4개:** `Unit`, `Integration`, `Smoke`, `AllTests`에 프로젝트 경로와 타깃 ID가 적혀 있다.
- **UI 테스트:** 시나리오와 검증 내용은 바뀌지 않는다.

### 빌드·CI·배포

- **프로젝트 파일:** `Danogotchi.xcodeproj`, 스킴 2개(`Danogotchi-dev`, `Danogotchi`)
- **CI 워크플로 4개:** `ci-develop-pr`, `ci-develop-push`, `ci-main-pr`, `ci-main-push`가 `Danogotchi.xcodeproj`를 직접 가리킨다.
- **공용 액션**
  - `packages`: SPM 패키지를 `DerivedData/Danogotchi-*/SourcePackages`에서 캐시한다.
  - `compilation-cache`: 캐시 키를 `project.pbxproj`와 `Package.resolved`로 만든다.
- **배포:** `fastlane/Fastfile`이 프로젝트 경로를 쓰고, 심볼 업로드 도구를 `SourcePackages` 안에서 찾는다. Crashlytics 실행 스크립트도 이 위치를 쓴다.
- **외부 패키지:** TCA, Firebase, Amplitude, SwiftLint 플러그인

### 문서와 규칙

- `.swiftlint.yml`: 의존 방향 규칙과 경로(`/Danogotchi/<레이어>/`)
- `CLAUDE.md`: 빌드·린트 명령, `project.pbxproj` 규칙, 레이어 규칙(`Vendor` 추가, `Testing` 이름 변경)
- `docs/rules/architecture-rules.md`
  - **P1(의존 방향):** SwiftLint로 검사한다고 되어 있다. 컴파일러와 CI 검사가 맡는 부분을 더해야 한다.
  - **P2(Repository 구현은 Data에 둔다):** Firestore 저장소를 `Vendor`로 옮기는 결정과 어긋난다. 예외를 적어야 한다.
  - **P5(DTO는 Data 밖에서 쓰지 않는다)**
    - Firestore DTO 2개도 `Vendor`로 옮기므로 같은 예외가 필요하다.
    - "타깃이 하나라 `internal`로는 숨겨지지 않는다"는 설명이 맞지 않게 된다. 모듈을 나누면 `internal`로 숨길 수 있다.
  - **D10(Mock은 `#if DEBUG`로 감싼다):** 규칙은 유지하고, "Testing 타깃을 분리하기 전까지"라는 조건과 경로를 고친다.
  - **"보류 (Tuist 적용 시 결정)":** 이 문서의 결정으로 정리한다.
- `docs/rules/tca-rules.md`: 논의가 필요한 항목의 "모듈 단위"

## 제약 (Constraints)

- v2.7.0에 넣는다. 작업 브랜치는 `develop/v2.7.0`에서 만들어 `develop/v2.7.0`으로 PR을 보낸다.
- **이번 범위는 모듈화까지다.** Core Data 저장소를 App Group으로 옮기는 일과 위젯은 별도 intent로 쓴다.
- 사용자가 쓰는 기능의 동작과 모습을 바꾸지 않는다.
- Core Data 모델의 내용과 저장소 파일의 위치를 바꾸지 않는다.
- 최소 지원은 iOS 17.0이고, Swift 6 언어 모드를 유지한다. 로컬은 Xcode 27.3, CI는 Xcode 27.2를 쓴다.
- 기존 UI 테스트의 순서와 검증 내용은 수정하지 않는다.
- `Danogotchi/App/Secret/`은 Git에 없고, Claude는 읽거나 복사하지 않는다. 새 구조에서도 새 worktree와 CI가 지금처럼 이 폴더를 받아 빌드할 수 있어야 한다.
- 태그를 push하면 바로 TestFlight에 배포된다. 배포가 되는지는 태그를 찍기 전에 확인할 방법이 있어야 한다.
- 파일을 추가할 때 프로젝트 파일을 손으로 고치지 않는 지금의 편의를 유지한다.

## 열린 질문 (Open questions)

- **빌드 시간**
  - 무엇을 기준으로 하고, 얼마나 줄면 성공으로 볼 것인가? 로컬 증분·클린 빌드, CI 빌드 가운데 고른다. 로컬 빌드의 전환 전 시간은 아직 재지 않았다.
  - 증분 빌드가 줄어도 클린 빌드가 늘면 어떻게 볼 것인가? 비슷한 규모의 공개 앱은 [전환 뒤](https://github.com/Grit-23/Rephoto_Frontend_iOS/pull/109) 증분이 3.28초에서 2.03초로 줄고, 클린이 6.62초에서 7.29초로 늘었다.
  - 2차까지 나눈 뒤에도 목표에 못 미치면 어떻게 할 것인가?
- **빌드 캐시:** Tuist 모듈 캐시를 쓸 것인가? Tuist 계정이 필요하고, CI는 이미 Xcode 컴파일 캐시를 쓴다. 모듈을 나눈 뒤 CI 시간을 다시 재고 정할 것인가?
- **작업 단위와 순서:** PR을 어떻게 나눌 것인가? 옮기는 동안 옛 프로젝트를 함께 둘 것인가?
- **프로젝트 파일:** 생성되는 프로젝트 파일을 Git에서 뺄 것인가? 빼면 새 worktree와 CI에서 언제 생성할 것인가?
- **외부 패키지:** 어떤 방식으로 연결할 것인가? SwiftLint는 지금 빌드 플러그인인데 그대로 둘 것인가, 다른 방식으로 실행할 것인가?
- **테스트 타깃:** `DanogotchiTests` 하나로 둘 것인가, 모듈마다 나눌 것인가? 하나로 두면 모듈 단위 테스트를 어떻게 할 것인가? 005에서는 Unit·Integration·Live를 타깃으로 나누지 않고 태그로 구분하기로 했다.
- **기능별 예제 앱:** 기능 하나만 담아 실행하는 앱을 만들 것인가? 2차 분리 뒤에 가능하지만, 앱마다 의존성 조립을 따로 관리해야 한다. 이번에는 만들지 않고, 특정 화면을 확인하는 데 오래 걸릴 때 만드는 것을 권장한다.
- **Feature가 함께 쓰는 코드:** 2차에서 나눌 때 `VisibleScreen`(화면 이동)과 `AlertState.notice`(알림)를 어디에 둘 것인가? 여러 Feature 모듈이 쓰고, 알림은 TCA를 쓴다.
- **리소스 위치:** 화면 문구, 글꼴, 에셋, 스프라이트를 `App`에 둘 것인가, 쓰는 모듈로 옮길 것인가? 날씨 스프라이트가 약 12MB라 나중에 위젯이 함께 가져가지 않아야 한다.
- **크래시·분석 기록:** SDK를 떼어낸 뒤 연결을 빠뜨리면 오류 없이 기록만 사라진다. 무엇으로 확인할 것인가?
- **SwiftUI Preview:** static으로 연결하면 Preview가 깨질 수 있다. 깨지면 개발 빌드만 바꿀 것인가?
- **린트 규칙:** 컴파일러가 막는 규칙은 `.swiftlint.yml`에서 지울 것인가? 선언하지 않은 모듈을 import하는 것은 무엇으로 막을 것인가?
- **비교 자료:** 무엇을 남길 것인가? 예: 로컬·CI 빌드 시간, 모듈 수, `public` 선언 수, 앱 크기, 의존 방향 린트 규칙 수

## (추가) 이번 목표가 아닌 것

- **코드 소유권, 충돌 감소, 병렬 작업:** 팀이 나눠 개발할 때 효과가 큰 이점이다. 혼자 개발하므로 모듈을 나누는 기준으로 삼지 않는다.
- **UIKit 화면의 점진적 교체:** 남은 UIKit 화면은 사진 자르기, 메일, Safari를 감싼 3개뿐이라 모듈화로 얻을 것이 없다.

## (추가) 결정

2026-12-25 사용자 결정이다. spec은 이 방식을 전제로 쓴다.

- **도구:** Tuist를 쓴다.
- **나누는 단위:** 1차로 레이어별 모듈 8개로 나누고, `App`이 이들을 조립한다.

  | 모듈 | 담는 것 | 의존하는 모듈 |
  |---|---|---|
  | `Domain` | 엔티티, 유스케이스, 프로토콜 | 없음 |
  | `Util` | 로그와 공용 도구. 외부 SDK 없음 | 없음 |
  | `Core` | 네트워크와 저장소의 바탕 | `Util` |
  | `Data` | 저장소 구현. Firestore 제외 | `Domain`, `Core`, `Util` |
  | `DesignSystem` | 토큰과 공용 화면 부품 | `Domain`, `Util` |
  | `Vendor` | Firebase·Amplitude를 쓰는 구현 | `Domain`, `Util` |
  | `Feature` | 모든 화면과 Reducer, Client | `Domain`, `DesignSystem`, `Util`. `#Preview`만 `DomainTesting` |
  | `DomainTesting` | Mock, Fake, 예시 값 | `Domain` |

- **Feature 분리:** 1차에서는 모듈 하나로 두고, 2차에서 흐름 단위로 나눈다. 두 단계 모두 이번 작업에 넣고, 1차가 끝난 뒤와 2차가 끝난 뒤에 빌드 시간을 각각 잰다.
  - 이유: 레이어로만 나누면 `Feature` 하나에 7,115줄, 앱 코드의 절반이 남는다. [Asana 사례](https://asana.com/inside-asana/scaling-a-mature-ios-codebase-with-tuist)에서도 빌드 시간은 Feature를 떼어냈을 때 크게 줄었고, 아래 레이어를 나눈 것은 영향이 작았다.

  | 2차 묶음 | 지금 폴더 | 줄 수 |
  |---|---|---|
  | 학습 통계 | StudyStats, StudyStatsDetail, StudyStatsWordList, Calendar, CalendarDetail | 1,561 |
  | 단어장 | Library, VocabBookDetail, AddVocab | 957 |
  | 퀴즈 | Quiz, CompleteQuiz | 802 |
  | 시작·설정 | Onboarding, EggSelection, Setting, PhotoTheme, SearchTheme | 2,278 |
  | 메인 | App, Main, Pet, ExploreVocab, Alert, Navigation | 1,517 |

  - 메인만 나머지 네 묶음에 의존하고, 네 묶음은 서로 의존하지 않는다. `Alert`와 `Navigation`은 여러 묶음이 쓰므로 둘 곳을 열린 질문에서 정한다.
  - 화면마다 나누지는 않는다. `StudyStats`와 `Calendar`처럼 서로 참조하는 화면은 순환이 생긴다.
- **Feature Interface:** 만들지 않는다. TCA에서는 부모 Reducer가 자식의 구체 타입을 알아야 해서 숨길 수 있는 것이 적다.
- **조립:** 지금처럼 `App/DI`에서 한다. DI 전용 모듈은 만들지 않는다.
- **외부 SDK:** `CrashReporter`와 `AnalyticsReporter`의 API는 `Util`에 두고, 실제 전송은 `Vendor`로 옮겨 `App`이 연결한다. Firebase를 켜는 `AppDelegate`와 Firestore 오류를 판단하는 `CrashReportPolicy`는 `App`에 남긴다.
- **연결 방식:** 모두 static으로 시작한다.
- **테스트 더블 모듈의 이름:** `Testing`이 아니라 `DomainTesting`으로 한다. `Testing`은 Apple의 Swift Testing과 모듈 이름이 같다. 작은 예제로 확인하니 우리 모듈이 먼저 잡혀 `@Test`와 `#expect`를 찾지 못했다.
- **Mock 격리:** 모듈로 옮긴 뒤에도 `#if DEBUG`를 유지한다(D10). 배포 빌드에서 Mock이 빠지는 지금의 방식을 그대로 쓴다.
- **Preview 플래그:** 프로젝트를 생성할 때 Mock을 넣을지 고르는 플래그는 쓰지 않는다. `#if DEBUG`로 이미 걸러지고, 배포할 때 값을 잘못 줄 위험만 늘어난다.

spec을 쓸 때 "Feature별 Interface를 두는 구조(TMA)", "레이어로만 나누기", "처음부터 dynamic", "SPM 로컬 패키지만 사용", "Preview 플래그로 Mock 격리"는 "기각한 대안"으로 옮긴다.
