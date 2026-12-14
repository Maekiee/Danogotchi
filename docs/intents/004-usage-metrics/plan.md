# Plan: 앱 사용 지표 확인하기 (Amplitude) (from intent.md 2026-12-10)
Source: ./spec.md
Status: approved

## 바뀌는 파일 (Files that change)

경로는 `Danogotchi/` 또는 `DanogotchiTests/` 기준이고, 괄호 안 숫자는 작업 순서의 단계다.

- `Danogotchi.xcodeproj/project.pbxproj`, `Package.resolved` (modified, 1, 사용자가 Xcode에서)
- `App/Secret/Secrets.xcconfig` (modified, 1, 사용자가 직접. Git에 없음)
- `Info.plist` (modified, 1)
- `Data/Remote/APIConfig.swift` (modified, 1)
- `Util/AnalyticsReporter.swift` (new, 2)
- `Util/CrashReporter.swift` (modified, 2)
- `App/AppDelegate.swift` (modified, 2)
- `DanogotchiTests/AnalyticsReporterTests.swift` (new, 2)
- `Domain/Common/AnalyticsTracking.swift` (new, 3)
- `Domain/Common/AnalyticsEvent.swift` (new, 3)
- `Data/Analytics/DefaultAnalyticsTracker.swift` (new, 3)
- `App/DI/AppDependencies.swift`, `App/DI/AppDIContainer.swift` (modified, 3~8)
- `DanogotchiTests/AnalyticsEventTests.swift`, `DanogotchiTests/AnalyticsTestSupport.swift` (new, 3)
- 4~8단계 UseCase와 DI, 테스트 (modified, 아래 단계별 목록)
- `docs/intents/004-usage-metrics/plan.md` (체크 표시, 매 단계)

## 작업 순서 (Order of work)

규칙

- 구현 전에 intent·spec·plan을 커밋한다. 메시지: `docs: Amplitude 사용 지표 intent, spec, plan 작성`
- 단계마다 확인이 통과하면 체크하고 커밋 하나로 남긴다. 수정한 파일에는 `swiftformat <파일>`을 돌린다.
- 확인이 두 번 실패하면 멈추고 알린다.
- 1단계는 사용자 작업이 필요하므로, 1단계 안내 후 사용자가 끝냈다고 할 때까지 기다린다.
- push와 PR 생성은 사용자에게 확인받은 뒤에 한다.

### 이벤트 공통 규칙 (4~8단계)

- UseCase 생성자 마지막에 `analytics: AnalyticsTracking`을 필수 인자로 추가한다. 기본값을 두지 않는다.
- 저장·처리가 끝난 뒤, `return` 직전에 `analytics.track(...)`을 부른다. `throw`나 `rejection`이 있는 경로에서는 부르지 않는다.
- DI에서는 `dependencies.analytics`를 넘긴다.
- 기존 테스트의 생성 코드에는 `analytics: NoopAnalyticsTracker()`를 넣는다. 새 테스트는 `SpyAnalyticsTracker`로 이벤트를 확인한다.
- 단계마다 새 테스트: 성공하면 이벤트가 정확히 한 번 기록된다 / 실패하면 기록되지 않는다.

### 단계

- [x] 1. SDK와 키 연결
  - 사용자: Xcode에서 File > Add Package Dependencies → `https://github.com/amplitude/Amplitude-Swift`, Up to Next Major `1.20.2`, 제품 `AmplitudeSwift`를 Danogotchi 타깃에만 추가한다.
  - 사용자: 개발용·출시용 Amplitude 프로젝트를 만들고 `Secret/Secrets.xcconfig`에 아래 두 줄을 넣는다.
    - `AMPLITUDE_API_KEY[config=Debug] = <개발용 키>`
    - `AMPLITUDE_API_KEY[config=Release] = <출시용 키>`
  - 사용자: 원래 작업 폴더의 Secret에도 같은 줄을 넣고 `APP_SECRETS`를 갱신한다: `tar czf - -C Danogotchi/App Secret | base64 | gh secret set APP_SECRETS` (`.github/actions/setup`이 `Danogotchi/App`에 푸는 형식과 같다)
  - Claude: `Info.plist`에 `AmplitudeAPIKey` = `$(AMPLITUDE_API_KEY)`를 추가하고, `APIConfig`에 `enum Amplitude { static let apiKey: String = APIConfig.value("AmplitudeAPIKey") }`를 추가한다.
  - 확인: `build` 성공. 키 값은 출력하지 않는다.
- [x] 2. Amplitude 시작과 화면 조회
  - `Util/AnalyticsReporter.swift`: `enum AnalyticsReporter`
    - `private static var amplitude: Amplitude?`
    - `static func configure(apiKey:userID:)`: `apiKey`가 빈 문자열이면 `AppLogger`로 경고만 남기고 만들지 않는다. 아니면 `Configuration(apiKey:, userId:, serverZone: .US, logLevel: DEBUG면 .debug 아니면 .warn, trackingOptions: TrackingOptions().disableTrackIDFV(), autocapture: [.sessions, .appLifecycles], enableAutoCaptureRemoteConfig: false)`
    - `static func track(name: String, properties: [String: Any])`: `amplitude?.track(eventType:eventProperties:)`. 설정 전에는 아무것도 하지 않는다.
    - `static func screenViewed(_ name: String)`: `amplitude?.track(event: ScreenViewedEvent(screenName: name))`
    - `static func isTestRun(environment:arguments:) -> Bool`: `XCTestConfigurationFilePath` 환경 변수나 `-uiTestingReset` 인자가 있으면 true
  - `CrashReporter.screenDidAppear`: 끝에 `AnalyticsReporter.screenViewed(name)` 한 줄 추가
  - `AppDelegate`: `CrashReporter.setUserID` 다음에, `isTestRun`이 아니면 `AnalyticsReporter.configure(apiKey: APIConfig.Amplitude.apiKey, userID: installationID)`. installationID는 `CrashReporter`와 같은 값을 한 번 읽어 함께 쓴다.
  - 테스트: `AnalyticsReporterTests`. `isTestRun`의 세 경우(환경 변수, 인자, 둘 다 없음), 빈 키로 `configure`하면 만들지 않고 `track`이 아무것도 하지 않는다
  - 확인: 단위 테스트 `AnalyticsReporterTests`, `CrashReporterTests`. 개발 빌드를 시뮬레이터에서 실행해 Xcode 콘솔에 Amplitude debug 로그로 전송이 보이는지 확인하고, 사용자가 개발용 프로젝트에서 `[Amplitude] Application Installed`·`Opened`·`Screen Viewed`를 확인한다. Amplitude 첫 이벤트 연결도 여기서 끝난다.
    - 이벤트가 프로젝트에 도착했는지는 사용자가 `! npx --yes --package=@amplitude/developer-cli@0.7.0 amp events check-ingestion-by-api-key --api-key "<개발용 키>" --region us --timeout-seconds 100`로 한 번 확인한다. 키가 들어가므로 Claude가 실행하지 않는다. 결과는 최근 8시간 안에 이벤트가 하나라도 들어왔는지만 알려 준다. SDK가 최대 30초 모아 보내므로 앱을 백그라운드로 보낸 뒤 실행한다.
- [x] 3. 이벤트 타입과 주입 경로
  - `Domain/Common/AnalyticsTracking.swift`: `protocol AnalyticsTracking { func track(_ event: AnalyticsEvent) }`와 `struct NoopAnalyticsTracker`
  - `Domain/Common/AnalyticsEvent.swift`: `enum AnalyticsEvent: Equatable`. spec 이벤트 목록의 13개 case(자동 수집과 화면 조회 제외). `var name: String`, `var properties: [String: AnyHashable]`. 비교 테스트를 위해 `AnyHashable`을 쓴다.
    - 속성 값: `BookTopic`·`PetType`·`PartOfSpeech`는 `rawValue`, `VocabBookKey`는 `id`, `PetCareStat`도 `rawValue`, `AppearanceMode`(Int rawValue)는 `String(describing:)`
  - `Data/Analytics/DefaultAnalyticsTracker.swift`: `AnalyticsReporter.track(name: event.name, properties: event.properties.mapValues(\.base))`. `.base`로 풀어 SDK가 JSON으로 바꿀 수 있게 한다.
  - `AppDependencies`에 `let analytics: AnalyticsTracking` 추가, `AppDIContainer`에서 `DefaultAnalyticsTracker()`를 넣는다.
  - `DanogotchiTests/AnalyticsTestSupport.swift`: `final class SpyAnalyticsTracker: AnalyticsTracking { var events: [AnalyticsEvent] }` (`AnalyticsEvent`가 `Equatable`이므로 비교 가능)
  - 테스트: `AnalyticsEventTests`. case마다 이름과 속성 키·값이 spec 표와 같다.
  - 확인: `AnalyticsEventTests`, `AppDIContainerTests`
- [x] 4. 온보딩 이벤트
  - `SelectInterestUseCase` → `interest_selected(topic)`: 다른 단어장 끄기 루프가 끝난 뒤
  - `SaveThemeUseCase` → `theme_saved(source: search)`, `SavePhotoThemeUseCase` → `theme_saved(source: photo)`: 저장 성공 뒤
  - `CreatePetUseCase` → `pet_created(pet_type)`: `createPet`이 돌려준 펫의 `id`가 새로 만든 펫의 `id`와 같을 때만. 이미 펫이 있어 기존 펫이 돌아오면 보내지 않는다.
  - DI
    - `OnboardingDIContainer`: `SelectInterestUseCase`에 `analytics`를 넘긴다. 내부 `SetActiveBookUseCase`를 Noop으로 만드는 일은 그 UseCase에 인자가 생기는 6단계에서 한다.
    - `AppDependencies.makeSearchThemeViewModel`, `makePhotoThemeFeature`
    - `AppDIContainer.seedMainFlowForUITesting`: `NoopAnalyticsTracker()`
  - 영향받는 테스트: `SelectInterestUseCaseTests`, `OnboardingInterestViewModelTests`, `PersistenceViewModelTests`, `SaveThemeUseCaseTests`, `SavePhotoThemeUseCaseTests`, `PetPersistenceTests`, `OnboardingPetNameViewModelTests`
  - 확인: 위 테스트 전체
- [x] 5. 퀴즈 이벤트
  - `StartQuizUseCase` → `quiz_started(word_count)`: `.success`를 돌려주는 두 경로 모두. `word_count`는 `QuizData.words.count`
  - `EarnExperienceUseCase.commit` → `quiz_completed(total, correct, accuracy)`: `addExperience` 성공 뒤. `accuracy`는 `total > 0`이면 `correct * 100 / total`을 반올림, 아니면 0
    - `commitFailed` 뒤 재시도는 성공한 한 번만 기록되므로 중복되지 않는다.
  - DI: `AppDependencies.makeStartQuizUseCase`, `QuizDIContainer.makeQuizViewModel`
  - 영향받는 테스트: `StartQuizUseCaseTests`, `EarnExperienceUseCaseTests`, `StudyStatsPersistenceTests`, `PetPersistenceTests`, `PersistenceFailureTests`
  - 확인: 위 테스트 전체, `QuizViewModelTests`
- [x] 6. 단어 이벤트
  - `AddVocabUseCase` → `vocab_added(part_of_speech)`
  - `ToggleSaveVocabUseCase` → `recommended_vocab_toggled(is_saved)`: 반환값을 그대로 속성으로
  - `SetActiveBookUseCase` → `vocab_book_toggled(book, is_active)`: 저장한 세 경로(기존 단어장 변경, 내려받은 뒤 기존 단어장 변경, 새로 가져오기). `guard isActive else { return }`처럼 바뀐 게 없는 경로는 보내지 않는다.
  - DI: `LibraryDIContainer`, `AppDependencies.makeToggleSaveVocabUseCase`, `makeSetActiveBookUseCase`, `OnboardingDIContainer`(Noop, 4단계 참고)
  - 영향받는 테스트: `AddVocabViewModelTests`, `PersistenceViewModelTests`, `VocabBookDetailViewModelTests`, `VocabUseCaseTests`, `SelectInterestUseCaseTests`, `OnboardingInterestViewModelTests`, `PersistenceFailureTests`
  - 테스트 추가: 관심사 선택이 `vocab_book_toggled`를 보내지 않는다(`OnboardingDIContainer`로 만든 UseCase 기준이 어려우면 `SelectInterestUseCase`에 Noop을 넣은 `SetActiveBookUseCase`를 넘겨 확인)
  - 확인: 위 테스트 전체
- [x] 7. 펫 이벤트
  - `CarePetUseCase` → `pet_cared(stat)`, `LevelUpPetUseCase` → `pet_leveled_up(level)`(증가한 뒤 레벨), `RevivePetUseCase` → `pet_revived`: 결과가 있고 `rejection == nil`일 때만
  - DI: `MainDIContainer`
  - 영향받는 테스트: `PetPersistenceTests`, `PetViewModelTests`
  - 확인: 위 테스트 전체
- [x] 8. 설정 이벤트
  - `StudyReminderUseCase.setEnabled` → `study_reminder_toggled(is_enabled)`. `refresh()`는 보내지 않는다.
  - `AppearanceModeUseCase.set` → `appearance_mode_changed(mode)`. `applySaved()`는 보내지 않는다.
  - DI: `AppDependencies.makeStudyReminderUseCase`, `makeAppearanceModeUseCase`
  - 영향받는 테스트: `StudyReminderUseCaseTests`, `AppearanceModeUseCaseTests`
  - 확인: 위 테스트 전체
- [x] 9. 전체 확인과 PR
  - 단위 테스트 전체, 린트, 스모크 UI 테스트(`-retry-tests-on-failure -test-iterations 2`)
  - 개발 빌드로 온보딩 → 퀴즈 완료 → 펫 돌보기 → 설정 변경을 MobileBuildMCP로 진행한다. 사용자가 개발용 프로젝트에서 이벤트와 속성, 사용자 ID, 국가를 확인한다. 도착 여부만 먼저 볼 때는 2단계의 `amp` 확인 명령을 쓴다.
  - push와 `develop/v2.5.0` 대상 PR 생성은 사용자 확인 뒤. PR 본문에 출시 전 사용자 작업(아래 "증명"의 앱 밖 확인)을 적는다.
- [ ] 10. 출시 전 작업 (`v*.*.*` 태그 push 전)
  - [x] 출시용 키: Amplitude 출시용 프로젝트를 만들고 `Secrets.xcconfig`의 `AMPLITUDE_API_KEY[config=Release]`에 키를 넣는다. 지금 Release 빌드는 빈 키라 이벤트를 보내지 않는다.
  - [x] `APP_SECRETS` 갱신: `COPYFILE_DISABLE=1 tar czf - -C Danogotchi/App Secret | base64 | gh secret set APP_SECRETS`
  - [x] Amplitude 프로젝트 설정: IP 원본을 저장하지 않는지 확인하고, 지역·도시 계산을 끌 수 있으면 끈다. 개발용·출시용 프로젝트 모두 확인한다. → 끄는 설정이 없어 그대로 둔다(계획 변경 기록 2026-12-11)
  - [ ] App Store 개인정보 항목 갱신: 사용 데이터(제품 상호작용), 식별자(사용자 ID), 대략적인 위치. 모두 "신원과 연결되지 않음", "추적에 사용하지 않음".
  - [ ] 개인정보 처리방침 페이지(설정 > 개인정보 처리방침 링크)에 Amplitude 사용을 추가한다.
  - [ ] UI 테스트 전체 실행(`-retry-tests-on-failure -test-iterations 2`)
  - [ ] TestFlight 배포 뒤 이벤트가 출시용 프로젝트에만 들어오고 개발용 프로젝트에는 들어오지 않는지 확인한다.

## 위험 (Risks)

- 가장 위험한 단계: 1단계 키 연결. 구성별 키가 바뀌어 들어가면 개발 이벤트가 출시용 프로젝트에 쌓인다. 키 값을 볼 수 없으므로 2단계에서 개발 빌드 이벤트가 개발용 프로젝트에만 보이는지 사용자가 확인하고, 출시용은 TestFlight로 확인한다.
- `APP_SECRETS`를 갱신하지 않으면 CI와 TestFlight 빌드에서 `$(AMPLITUDE_API_KEY)`가 빈 문자열로 펼쳐진다. `APIConfig.value`는 빈 문자열을 통과시키므로 앱은 죽지 않고, 이벤트만 조용히 빠진다. 1단계에서 갱신하고, 출시 전 TestFlight 확인(증명)으로 잡는다.
- SDK 원격 설정을 꺼도, SDK 버전이 바뀌며 기본 자동 수집이 달라질 수 있다. 패키지를 Up to Next Major로 고정하고, 업데이트 때 이벤트 목록을 다시 확인한다.
- 4~8단계에서 UseCase 생성자가 바뀌어 한 단계 안에서 컴파일 에러가 넓게 난다. 단계마다 영향받는 테스트를 위에 적어 두었고, 전부 고칠 때까지 커밋하지 않는다.
- Swift 5 모드라 `AnalyticsReporter`의 `static var`가 동시성 경고 없이 컴파일되지만, 이후 Swift 6 전환 때 `nonisolated(unsafe)`나 `@MainActor`가 필요하다. `CrashReporter`의 `shouldRecord`와 같은 상황이다.

## 선택하지 않은 방법 (Alternatives not chosen)

- `analytics` 인자에 기본값(Noop) 두기: 테스트 수정은 줄지만 DI에서 빠뜨려도 컴파일되어 출시 빌드에서 이벤트가 조용히 빠진다(2026-12-10 결정).
- 관심사 선택에서도 `vocab_book_toggled` 보내기: 모든 사용자가 온보딩에서 한 번씩 세어져 단어장 사용률이 부풀려진다(2026-12-10 결정).
- Claude가 `project.pbxproj`에 패키지를 손으로 추가: ID 충돌·항목 누락 위험. Xcode가 정확히 갱신한다(2026-12-10 결정).
- 화면 조회를 `AnalyticsTracking`으로 Feature에 주입: 화면마다 고쳐야 한다. 이미 모든 화면이 부르는 `CrashReporter.screenDidAppear` 한 곳을 쓴다.
- `AnalyticsEvent.properties`를 `[String: Any]`로 두기: 테스트에서 비교할 수 없다.
- Amplitude AI 프롬프트로 설정: 키를 코드에 직접 쓰고 자동 수집을 모두 켜는 방식이라 spec과 맞지 않는다. 연결 순서(SDK 추가 → 초기화 → 첫 이벤트 확인)는 같다.

## 증명 (Proof)

- 단위 테스트: `AnalyticsReporterTests`, `AnalyticsEventTests`, 4~8단계 UseCase별 성공·실패 이벤트 테스트, 기존 단위 테스트 전체 통과
- 린트, 스모크 UI 테스트 통과
- 개발 빌드: MobileBuildMCP로 9단계 흐름을 진행하고 스크린샷을 남긴다. 사용자가 개발용 프로젝트에서 spec 표의 이벤트가 installationID 사용자와 국가와 함께 보이는지 확인한다.
- 앱 밖 확인(사용자, 출시 전)
  - TestFlight 빌드 이벤트가 출시용 프로젝트에만 들어온다.
  - Amplitude의 IP 원본 저장과 지역·도시 계산은 그대로 둔다(계획 변경 기록 2026-12-11).
  - App Store 개인정보 항목과 개인정보 처리방침을 갱신했다.

## 계획 변경 기록 (Deviations)

- 2026-12-10 (구현 전, 사용자 승인): Amplitude 공식 설정 가이드(`amp skills get first-event-ios`)와 비교해 2·9단계를 고쳤다.
  - 빈 키 처리: 키가 비면 Amplitude를 만들지 않는다. `APP_SECRETS` 누락 시 이벤트가 조용히 빠지는 위험을 로그로 드러낸다.
  - `serverZone: .US`를 명시한다. 기본값에 기대지 않는다.
  - 도착 확인에 `amp events check-ingestion-by-api-key`를 추가한다. 키가 들어가므로 사용자가 실행한다.
  - 가이드의 "자동 수집은 SDK 기본값만"은 따르지 않는다. spec에서 앱 생명주기 수집을 켜기로 정했다.
- 2026-12-10 (1단계): 출시용 프로젝트를 아직 만들지 않아 `AMPLITUDE_API_KEY[config=Release]`와 `APP_SECRETS` 갱신을 미룬다. Release 빌드는 빈 키라 Amplitude를 시작하지 않는다. `v*.*.*` 태그 push 전에 반드시 넣는다.
- 2026-12-10 (2단계): `enableDiagnostics: false`를 추가했다. 개발 빌드 실행 로그에서 Crashlytics가 "SIGABRT 등에 Crashlytics가 아닌 핸들러(AmplitudeCore CrashCatcher)가 있어 크래시 보고를 방해할 수 있다"고 경고했다. 이 핸들러는 SDK 진단 기능이 원격 설정으로 켜는 것이고, 진단은 SDK 상태를 Amplitude에 보내는 용도라 지표와 관계없다.
- 2026-12-11 (PR 전 코드 리뷰): UI 테스트 판별을 `-uiTestingReset` 하나에서 `-uiTesting*` 인자나 `*_UI_TEST` 환경 변수로 넓혔다. `StudyStatsUITests`가 `-uiTestingReset` 없이 `STUDY_STATS_UI_TEST` 환경 변수로만 앱을 띄워 개발용 프로젝트에 이벤트를 보내고 있었다.
- 2026-12-10 (1단계): Xcode가 패키지 최소 버전을 `1.0.0`으로 넣었다(해석된 버전은 1.20.3). 2026-12-11 사용자 결정으로 plan대로 `1.20.2`로 올렸다.
- 2026-12-11 (PR 전 정리): `quiz_completed`의 `accuracy`를 내림에서 반올림으로 바꿨다. 학습 통계 화면(`VocabStats.accuracyPercent`, `CalendarStyle.percentValue`)이 반올림이라 3문제 중 2개 정답이 앱에서는 67, Amplitude에서는 66으로 달라진다.
- 2026-12-11 (9단계 완료 뒤): PR #43을 머지했다. 증명의 "앱 밖 확인"과 미뤄 둔 Release 키·`APP_SECRETS` 작업을 10단계로 모아 체크리스트로 관리한다.
- 2026-12-11 (10단계 3번, 사용자 결정): Amplitude 웹 화면에는 IP 원본 저장이나 지역·도시 계산을 끄는 프로젝트 설정이 없다. Support에 수집 후 IP 삭제를 요청하거나 SDK에서 IP를 끄는 방법만 있고, SDK에서 끄면 국가가 기기의 지역 설정 기준으로 바뀐다. 국가별 지표를 IP 기준으로 보기 위해 지금 상태를 그대로 둔다. spec의 개인정보 문구도 실제 상태에 맞췄다.
