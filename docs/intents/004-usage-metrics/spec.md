# Spec: 앱 사용 지표 확인하기 (Amplitude)
Source: ./intent.md
Status: approved

## 목표 (Objective)

- 개발자가 기능 사용률, 학습 참여, 온보딩 퍼널, 리텐션을 Amplitude에서 보고 다음 기능의 우선순위를 정한다.
- 지표마다 어떤 이벤트로 재는지를 이 문서에 남겨, 나중에 지표를 바꿀 때 비교 기준으로 쓴다.
- 성공한 상태
  - 출시 빌드의 이벤트는 출시용 Amplitude 프로젝트에만 쌓인다.
  - 개발 빌드의 이벤트는 개발용 프로젝트에만 쌓이고, 개발자가 바로 확인할 수 있다.

## 사용자 시나리오와 인수 조건 (User stories & acceptance criteria)

- 개발자는 Amplitude에서 온보딩 퍼널을 본다.
  - 인수 조건: 관심사 선택 화면 조회 → 관심사 선택 → 테마 저장 → 알 선택 → 펫 생성 → 첫 퀴즈 완료의 단계별 전환율을 아래 이벤트만으로 만들 수 있다.
  - 퍼널 시작은 `[Amplitude] Application Installed`가 아니라 관심사 선택 화면 조회다. 기존 사용자는 업데이트 후 첫 실행에도 `Application Installed`가 기록되지만, 온보딩 화면은 보지 않는다.
- 개발자는 학습 참여를 본다.
  - 인수 조건: 퀴즈 시작 수, 완료 수, 완료한 퀴즈의 정답률, 하루 퀴즈 완료 수를 볼 수 있다.
- 개발자는 기능 사용률을 본다.
  - 인수 조건: 화면별 조회 사용자 수와 핵심 행동(단어 추가, 펫 돌보기 등) 사용자 수를 볼 수 있다.
- 개발자는 리텐션을 본다.
  - 인수 조건: 펫을 만든(`pet_created`) 사용자가 앱을 다시 실행한(`[Amplitude] Application Opened`) 비율을 D1·D7·D30으로 볼 수 있다.
  - 신규 사용자 리텐션의 시작 이벤트는 `pet_created`다. 같은 이유로 `Application Installed`를 시작 이벤트로 쓰지 않는다.
- 개발자는 위 지표를 국가별로 나눠 본다.
  - 인수 조건: 모든 이벤트에 Amplitude가 IP로 계산한 국가가 붙는다.
- 개발자는 개발 빌드(Danogotchi-dev)로 앱을 조작하고, 이벤트가 개발용 프로젝트에 들어오는지 확인한다.
  - 인수 조건: 개발 빌드에서 보낸 이벤트가 개발용 프로젝트에만 보이고 출시용 프로젝트에는 보이지 않는다.
- 사용자는 아무것도 바뀌지 않았다고 느낀다.
  - 인수 조건: 화면, 문구, 동작이 그대로다. 이벤트 전송이 실패해도 앱 동작에 영향이 없다.

## 요구사항 (Requirements)

### 이벤트 규칙

- 이름과 속성 키는 snake_case로 쓰고, 이벤트 이름은 `대상_과거형동사`로 짓는다. 예: `quiz_completed`
  - SDK 표준 이벤트(`[Amplitude] …`)는 SDK가 정한 이름을 그대로 쓴다.
  - Crashlytics custom key(`current_screen` 등)와 같은 표기다.
- 핵심 행동 이벤트는 UseCase가 저장이나 처리에 성공한 뒤 보낸다. 실패하거나 에러가 나면 보내지 않는다.
- 화면 조회는 기존 화면 기록 지점(`CrashReporter.screenDidAppear`) 한 곳에서 SDK의 `ScreenViewedEvent`로 보낸다. 화면 코드는 고치지 않는다.
- 사용자가 입력한 내용(단어, 뜻, 펫 이름, 사진)은 속성에 넣지 않는다.

### 이벤트 목록

| 이벤트 | 보내는 곳 | 속성 | 쓰는 지표 |
|---|---|---|---|
| `[Amplitude] Application Installed` | SDK 자동 수집 | - | 지표 기준으로 쓰지 않음(업데이트한 기존 사용자도 기록됨) |
| `[Amplitude] Application Opened` | SDK 자동 수집 | - | 리텐션 |
| `[Amplitude] Screen Viewed` | `CrashReporter.screenDidAppear` (`ScreenViewedEvent`) | `[Amplitude] Screen Name` | 기능 사용률, 온보딩 퍼널(알 선택 단계) |
| `interest_selected` | `SelectInterestUseCase` | `topic` | 온보딩 퍼널 |
| `theme_saved` | `SaveThemeUseCase`, `SavePhotoThemeUseCase` | `source`(`search`·`photo`) | 온보딩 퍼널, 기능 사용률 |
| `pet_created` | `CreatePetUseCase` | `pet_type` | 온보딩 퍼널(온보딩 완료) |
| `quiz_started` | `StartQuizUseCase` (`.success`일 때) | `word_count` | 학습 참여 |
| `quiz_completed` | `EarnExperienceUseCase.commit` | `total`, `correct`, `accuracy`(0~100 정수) | 학습 참여, 온보딩 퍼널(첫 학습) |
| `vocab_added` | `AddVocabUseCase` | `part_of_speech` | 기능 사용률 |
| `recommended_vocab_toggled` | `ToggleSaveVocabUseCase` | `is_saved` | 기능 사용률 |
| `vocab_book_toggled` | `SetActiveBookUseCase` | `book`(단어장 키), `is_active` | 기능 사용률 |
| `pet_cared` | `CarePetUseCase` (`rejection`이 없을 때만) | `stat` | 기능 사용률 |
| `pet_leveled_up` | `LevelUpPetUseCase` (`rejection`이 없을 때만) | `level` | 학습 참여 |
| `pet_revived` | `RevivePetUseCase` (`rejection`이 없을 때만) | - | 기능 사용률 |
| `study_reminder_toggled` | `StudyReminderUseCase.setEnabled` | `is_enabled` | 기능 사용률 |
| `appearance_mode_changed` | `AppearanceModeUseCase.set` | `mode` | 기능 사용률 |

- 온보딩 퍼널의 첫 단계는 `[Amplitude] Screen Viewed`(`[Amplitude] Screen Name` = `OnboardingInterestViewController`)로 잰다.
- 온보딩 퍼널의 알 선택 단계는 UseCase가 없으므로 `[Amplitude] Screen Viewed`(`[Amplitude] Screen Name` = `OnboardingPetNameViewController`)로 잰다.
- 하루 학습 횟수와 연속 학습일은 `quiz_completed`로 Amplitude에서 계산한다. 따로 이벤트를 두지 않는다.

### 사용자 식별과 자동 수집

- 사용자 ID: `InstallationIDRepository.installationID`. Crashlytics와 같은 값이다.
- 자동 수집: 세션과 앱 생명주기(설치·실행·업데이트)만 켠다(`autocapture: [.sessions, .appLifecycles]`). 화면 조회와 요소 상호작용 자동 수집은 끈다.
- 원격 설정(`enableAutoCaptureRemoteConfig`)을 끈다. 기본값은 켜짐이라, Amplitude 웹 설정만으로 위에서 끈 자동 수집이 켜질 수 있다.
- IP 주소는 기본값대로 보낸다. Amplitude 서버가 IP로 국가·지역·도시를 계산한다. SDK 설정으로는 지역·도시 계산을 끌 수 없다. Amplitude는 IP 원본도 저장하고, 웹 화면에는 이를 끄는 프로젝트 설정이 없다. 지금 상태를 그대로 둔다(2026-12-11 결정).
- IDFV는 수집하지 않는다. 광고 ID(IDFA)와 ATT 권한 요청은 쓰지 않는다.

### 개발용·출시용 분리

- Debug 구성(개발 빌드, 번들 ID `.dev`)은 개발용 프로젝트 키를, Release 구성은 출시용 프로젝트 키를 쓴다.
- 키는 `Secret/Secrets.xcconfig`에 구성별로 두고, Info.plist를 거쳐 `APIConfig`에서 읽는다. 기존 Weather 키와 같은 방식이다.
- 단위 테스트와 UI 테스트로 실행될 때는 보내지 않는다.
  - 단위 테스트는 앱을 호스트로 띄우므로 `XCTestConfigurationFilePath` 환경 변수로 구분한다.
  - UI 테스트는 모든 실행에 붙는 `-uiTestingReset` 인자로 구분한다.
- 개발 빌드에서는 SDK 로그 수준을 debug로 올려 Xcode 콘솔에서도 전송 여부를 본다.

### 개인정보

- 앱 안에 수집 끄기 설정을 두지 않는다.
- App Store 개인정보 항목을 갱신한다: 사용 데이터(제품 상호작용), 식별자(사용자 ID), IP로 계산한 국가·지역·도시에 해당하는 대략적인 위치 항목. 모두 "신원과 연결되지 않음", "추적에 사용하지 않음"이다.
- 개인정보 처리방침 페이지(설정 > 개인정보 처리방침 링크)에 Amplitude 사용을 추가한다.

## 설계 (Design)

- SDK: `Amplitude-Swift`를 Swift Package로 추가한다.
- 구조

| 위치 | 타입 | 역할 |
|---|---|---|
| `Domain/Common/AnalyticsTracking.swift` | `protocol AnalyticsTracking` | `track(_ event: AnalyticsEvent)`. UseCase가 이 프로토콜에만 의존한다. |
| `Domain/Common/AnalyticsEvent.swift` | `enum AnalyticsEvent` | 위 이벤트 목록의 case와 각 case의 이름·속성 |
| `Util/AnalyticsReporter.swift` | `enum AnalyticsReporter` | Amplitude 인스턴스를 가진 정적 진입점. `CrashReporter`와 같은 형태. 설정, 사용자 ID, `track(name:properties:)` |
| `Data/Analytics/DefaultAnalyticsTracker.swift` | `DefaultAnalyticsTracker` | `AnalyticsTracking` 구현. `AnalyticsEvent`를 이름·속성으로 바꿔 `AnalyticsReporter`에 넘긴다. |

- 의존 방향: Domain은 Util을 쓰지 않으므로 UseCase는 프로토콜만 알고, Data의 구현이 Util을 부른다. 화면 조회는 Util 안에서 `CrashReporter.screenDidAppear`가 `AnalyticsReporter.screenViewed(_:)`를 부르고, 이것이 `ScreenViewedEvent`를 보낸다.
- 흐름
  - 앱 시작: `AppDelegate`에서 `FirebaseApp.configure()` 다음에 `AnalyticsReporter`를 설정한다. 테스트 실행이면 설정하지 않고, 설정 전 `track`은 아무것도 하지 않는다.
  - 핵심 행동: UseCase가 성공 → `analytics.track(.quizCompleted(...))` → `DefaultAnalyticsTracker` → `AnalyticsReporter` → Amplitude
  - 화면 조회: 기존 `.onAppear`/`viewDidAppear` → `CrashReporter.screenDidAppear` → `AnalyticsReporter`
- DI: `AppDependencies`가 `AnalyticsTracking` 하나를 만들고, 각 DI 컨테이너가 UseCase에 넘긴다.
- 디자인: 해당 없음 (화면 변경 없음)

## 적용한 제약과 정책 (Constraints applied)

- 개인정보: 사용자 입력값, IDFV, 광고 ID를 보내지 않는다. Amplitude가 IP로 대략적인 위치(국가·지역·도시)를 계산하고, IP 원본도 Amplitude에 저장된다. 지표에서는 국가만 본다. 사용자 ID는 앱이 만든 무작위 installationID다.
- 비밀값: Amplitude 키는 `Secret/Secrets.xcconfig`에만 둔다. 바꾸면 GitHub secret `APP_SECRETS`도 갱신한다.
- 의존 방향: CLAUDE.md의 Domain → Util 금지, Util → Domain 금지를 지킨다.
- 성능: SDK 기본 배치 전송을 쓰고, 메인 스레드에서 네트워크를 기다리지 않는다.

## 경계 (Boundaries)

- ✅ Always: UseCase에 `AnalyticsTracking` 주입, 영향받는 단위 테스트 수정과 테스트 더블 추가
- ⚠️ Ask first
  - 이벤트·속성 추가, 이름 변경, 삭제 (이 문서 갱신 포함)
  - `project.pbxproj`에 Swift Package 추가 (Xcode에서 직접 추가할지 먼저 묻는다)
  - `Secrets.xcconfig`와 `APP_SECRETS` 변경 (사용자가 직접 한다)
- 🚫 Never
  - Secret 파일을 읽거나 키 값을 코드, 문서, 로그, 커밋에 쓰기
  - 사용자 입력값을 이벤트 속성에 넣기
  - UI 테스트 파일 수정

## 성공 기준 (Success criteria)

- 단위 테스트: 이벤트를 보내는 UseCase마다, 성공하면 정해진 이벤트와 속성이 한 번 기록되고 실패하면 기록되지 않는다.
- 단위 테스트: `AnalyticsEvent`의 각 case가 위 표의 이름과 속성 키로 바뀐다.
- 기존 단위 테스트, 스모크 UI 테스트, 린트가 통과한다.
- 개발 빌드를 시뮬레이터에서 실행해 온보딩 → 퀴즈 완료까지 진행하면, 개발용 프로젝트의 이벤트 화면에 위 이벤트가 installationID 사용자로 보인다. (사용자가 Amplitude에서 확인)
- 출시용 프로젝트에는 개발 빌드와 테스트 실행의 이벤트가 없다.

## 우려사항 (Areas of concern)

- 코드로 증명하기 어려운 부분: Release 구성이 출시용 키를 쓰는지는 키 값을 볼 수 없어 직접 확인할 수 없다. TestFlight 빌드를 받아 출시용 프로젝트에 이벤트가 들어오는지 사용자가 확인해야 한다.
- 테스트 실행 구분: UI 테스트를 `-uiTesting*` 인자나 `*_UI_TEST` 환경 변수로 구분한다. 나중에 둘 다 없이 앱을 띄우는 UI 테스트가 생기면 개발용 프로젝트에 이벤트가 섞인다.
- `[Amplitude] Screen Name`은 타입 이름이다. 화면 타입 이름을 바꾸면 이전 데이터와 이어지지 않는다.
- Amplitude 무료 플랜의 월 이벤트 한도. 화면 조회가 이벤트 대부분을 차지할 것으로 보인다. 지금 사용자 수로는 넘지 않을 것으로 예상하지만 확인하지 않았다.
- 이벤트를 UseCase에서 보내므로 UseCase 생성자가 바뀌어, 기존 UseCase 단위 테스트의 생성 코드를 모두 고쳐야 한다.
- 서버 지역은 기본(US)을 쓴다. 사용자는 한국·일본이지만, 데이터 보관 위치 요구사항은 확인하지 않았다.
- IP로 계산한 국가·지역·도시는 App Store 개인정보 항목의 "대략적인 위치"로 신고한다. 출시 전에 Apple 기준을 확인해야 한다.
- Amplitude가 IP 원본을 저장한다. 끄려면 Support에 수집 후 IP 삭제를 요청하거나 SDK에서 IP를 꺼야 한다. SDK에서 끄면 국가가 기기의 지역 설정 기준으로 바뀐다.
- App Store 개인정보 항목과 개인정보 처리방침 갱신은 앱 밖의 작업이라 이 PR로 끝나지 않는다. 출시 전에 해야 한다.

## 기각한 대안 (Rejected alternatives)

- Firebase Analytics: 이미 Firebase를 쓰지만 intent에서 Amplitude로 정했다. 퍼널·리텐션 분석은 Amplitude가 더 바로 쓸 수 있다.
- 개발 빌드에서는 보내지 않기: 개발 중에 이벤트가 제대로 설정됐는지 확인할 수 없다(intent 결정).
- 개발용·출시용을 한 프로젝트에 보내고 속성으로 구분: 실수로 거르지 않으면 실제 지표가 오염된다.
- 화면 조회를 SDK 자동 수집으로 받기: SwiftUI 화면이 호스팅 컨트롤러 이름으로 잡힌다. 이미 모든 화면이 기록하는 `CrashReporter.screenDidAppear`를 쓰는 편이 정확하고 수정도 한 곳이다.
- 화면 조회를 직접 정의한 `screen_viewed`로 보내기: SDK 표준 `[Amplitude] Screen Viewed`가 Amplitude 기본 차트와 맞는다.
- IP 수집 끄기: 국가별 지표를 볼 수 없게 된다.
- 핵심 행동도 ViewModel에서 보내기: 화면마다 흩어지고, 같은 행동을 여러 화면에서 할 때 빠지기 쉽다. UseCase에서 보내기로 이미 정했다(2026-12-09).
- 사용자 속성(펫 단계, 단어 수 등) 추가: 지금 정한 네 지표에는 필요 없다. 필요해지면 추가한다.
- 단어 수정·삭제 이벤트: 네 지표에 쓰이지 않는다.

## intent의 열린 질문 처리 (Open questions)

- 사용자를 어떻게 식별할 것인가? → 확정: installationID를 사용자 ID로 쓴다. Crashlytics와 같은 값이다.
- 지표마다 필요한 이벤트와 속성, 핵심 이벤트와 화면 이벤트의 경계 → 확정: 위 이벤트 목록. 저장·처리가 있는 행동은 UseCase 이벤트로, 보기만 하는 기능은 `[Amplitude] Screen Viewed`로 잰다.
- 리텐션의 "다시 왔다" → 확정: 앱 실행(`[Amplitude] Application Opened`). 시작 이벤트는 `pet_created`(2026-12-11 수정)
- App Store 개인정보 항목과 개인정보 처리 안내, 수집 끄기 → 확정: 수집 끄기 설정은 넣지 않는다. 개인정보 항목과 처리방침만 갱신한다.

## 승인 (Sign-off)

2026-12-10 Maekiee

- 2026-12-10 수정(승인 후 사용자 요청): 원격 설정 끄기, 화면 조회를 `[Amplitude] Screen Viewed`로 변경, 국가별 지표를 위해 IP 수집 유지
- 2026-12-11 수정(코드 리뷰 지적, 사용자 결정): SDK가 업데이트한 기존 사용자의 첫 실행도 `Application Installed`로 기록하므로, 온보딩 퍼널은 관심사 선택 화면 조회부터, 신규 사용자 리텐션은 `pet_created`부터 센다. 코드는 바꾸지 않는다.
- 2026-12-11 수정(코드 리뷰 지적, 사용자 결정): Amplitude 서버가 IP로 국가뿐 아니라 지역·도시도 계산한다. SDK의 지역·도시 끄기 설정은 보내는 데이터를 바꾸지 않아, 코드는 바꾸지 않고 개인정보 문구와 출시 전 확인 항목을 실제 수집 범위에 맞춘다.
- 2026-12-11 수정(출시 전 확인, 사용자 결정): Amplitude 웹 화면에는 IP 원본 저장이나 지역·도시 계산을 끄는 설정이 없다. 국가별 지표를 IP 기준으로 보기 위해 IP 원본이 저장되는 지금 상태를 그대로 둔다. UI 테스트 구분 기준은 PR 전 코드 리뷰에서 넓힌 기준(plan 계획 변경 기록)에 맞춰 고쳤다.
