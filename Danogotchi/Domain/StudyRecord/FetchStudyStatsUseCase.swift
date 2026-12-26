import Foundation

public protocol FetchStudyStatsUseCase: Sendable {
    func execute(now: Date) async throws -> StudyStats
}

public struct DefaultFetchStudyStatsUseCase: FetchStudyStatsUseCase {
    let repository: LearningHistoryRepository

    public init(repository: LearningHistoryRepository) {
        self.repository = repository
    }

    @concurrent public func execute(now: Date) async throws -> StudyStats {
        let records = try await repository.fetchStatsRecords()
        try Task.checkCancellation()
        return StudyStats(records: records, now: now)
    }
}
