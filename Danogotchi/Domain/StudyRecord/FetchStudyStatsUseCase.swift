import Foundation

protocol FetchStudyStatsUseCase: Sendable {
    @concurrent func execute(now: Date) async throws -> StudyStats
}

final class DefaultFetchStudyStatsUseCase: FetchStudyStatsUseCase {
    private let repository: LearningHistoryRepository

    init(repository: LearningHistoryRepository) {
        self.repository = repository
    }

    @concurrent func execute(now: Date) async throws -> StudyStats {
        let records = try await repository.fetchStatsRecords()
        try Task.checkCancellation()
        return StudyStats(records: records, now: now)
    }
}
