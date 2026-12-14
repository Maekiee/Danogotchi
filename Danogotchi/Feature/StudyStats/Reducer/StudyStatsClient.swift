import ComposableArchitecture
import Foundation

@DependencyClient
struct StudyStatsClient {
    var fetch: @Sendable (_ now: Date) async throws -> StudyStats
    var reportError: @Sendable (_ error: Error) -> Void
}

extension StudyStatsClient: TestDependencyKey {
    static let testValue = Self()
}

extension DependencyValues {
    var studyStatsClient: StudyStatsClient {
        get { self[StudyStatsClient.self] }
        set { self[StudyStatsClient.self] = newValue }
    }
}
