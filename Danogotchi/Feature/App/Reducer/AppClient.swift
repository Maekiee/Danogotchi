import ComposableArchitecture
import Domain
import Util

/// 앱을 시작할 때 한 번 하는 준비. viewContext 저장소를 쓰므로 메인에서 실행
@DependencyClient
public struct AppClient: Sendable {
    var prepareDatabase: @MainActor @Sendable () throws -> Void
    var fetchOnboardingProgress: @MainActor @Sendable () throws -> OnboardingProgress
    var recordStoreContext: @MainActor @Sendable () throws -> Void
    var refreshReminder: @MainActor @Sendable () throws -> Void
    var reportError: @Sendable (Error) -> Void
}

extension AppClient: TestDependencyKey {
    public static let testValue = Self()
}

extension AppClient {
    public static func live(
        prepareDatabaseUseCase: PrepareDatabaseUseCase,
        fetchOnboardingProgressUseCase: FetchOnboardingProgressUseCase,
        refreshStudyReminderUseCase: RefreshStudyReminderUseCase,
        recordStoreContext: @escaping @MainActor @Sendable () throws -> Void,
        reportError: @escaping @Sendable (Error) -> Void
    ) -> Self {
        Self(
            prepareDatabase: {
                CrashReporter.log("db: prepare_start")
                try prepareDatabaseUseCase.execute()
                CrashReporter.log("db: prepare_success")
            },
            fetchOnboardingProgress: { try fetchOnboardingProgressUseCase.execute() },
            recordStoreContext: recordStoreContext,
            refreshReminder: { try refreshStudyReminderUseCase.execute() },
            reportError: reportError
        )
    }
}

extension DependencyValues {
    public var appClient: AppClient {
        get { self[AppClient.self] }
        set { self[AppClient.self] = newValue }
    }
}
