import ComposableArchitecture
import Domain
import Foundation

@DependencyClient
struct StudyStatsClient {
    var fetch: @Sendable () async throws -> StudyStats
    var reportError: @Sendable (_ error: Error) -> Void
}

extension StudyStatsClient: TestDependencyKey {
    static let testValue = Self()
}

extension StudyStatsClient {
    static func live(
        fetchStudyStatsUseCase: FetchStudyStatsUseCase,
        now: @escaping @Sendable () -> Date,
        reportError: @escaping @Sendable (Error) -> Void
    ) -> Self {
        Self(
            fetch: { try await fetchStudyStatsUseCase.execute(now: now()) },
            reportError: reportError
        )
    }
}

extension DependencyValues {
    var studyStatsClient: StudyStatsClient {
        get { self[StudyStatsClient.self] }
        set { self[StudyStatsClient.self] = newValue }
    }
}
