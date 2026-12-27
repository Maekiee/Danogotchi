import ComposableArchitecture
import Domain
import Foundation

@DependencyClient
public struct StudyStatsClient: Sendable {
    public var fetch: @Sendable () async throws -> StudyStats
    public var reportError: @Sendable (_ error: Error) -> Void
}

extension StudyStatsClient: TestDependencyKey {
    public static let testValue = Self()
}

extension StudyStatsClient {
    public static func live(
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
    public var studyStatsClient: StudyStatsClient {
        get { self[StudyStatsClient.self] }
        set { self[StudyStatsClient.self] = newValue }
    }
}
