import ComposableArchitecture
import OSLog

/// 앱을 시작할 때 한 번 하는 준비. viewContext 저장소를 쓰므로 메인에서 실행
@DependencyClient
struct AppClient: Sendable {
    /// 준비를 마친 뒤 처음 보일 흐름
    enum Entry: Equatable {
        case onboarding(hasSelectedTheme: Bool)
        case main
    }

    /// 데이터 준비 → 학습 알림 재예약 → 온보딩 완료 확인
    var start: @MainActor @Sendable () throws -> Entry
    var reportError: @Sendable (Error) -> Void
}

extension AppClient: TestDependencyKey {
    static let testValue = Self()
}

extension AppClient {
    static func live(
        databasePreparer: DatabasePreparing,
        recordStoreContext: @escaping @MainActor @Sendable () -> Void,
        studyReminderUseCase: StudyReminderUseCase,
        onboardingProgressUseCase: OnboardingProgressUseCase,
        reportError: @escaping @Sendable (Error) -> Void
    ) -> Self {
        Self(
            start: {
                CrashReporter.log("db: prepare_start")
                try databasePreparer.prepareIfNeeded()
                CrashReporter.log("db: prepare_success")
                recordStoreContext()

                do {
                    try studyReminderUseCase.refresh()
                } catch {
                    AppLogger.push.error("학습 알림 재예약 실패: \(String(describing: error), privacy: .public)")
                    reportError(error)
                }

                return try onboardingProgressUseCase.isComplete()
                    ? .main
                    : .onboarding(hasSelectedTheme: onboardingProgressUseCase.hasSelectedTheme)
            },
            reportError: reportError
        )
    }
}

extension DependencyValues {
    var appClient: AppClient {
        get { self[AppClient.self] }
        set { self[AppClient.self] = newValue }
    }
}
