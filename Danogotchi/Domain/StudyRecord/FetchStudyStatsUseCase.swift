import Foundation

protocol FetchStudyStatsUseCase: Sendable {
    func execute(now: Date) async throws -> StudyStats
}

struct DefaultFetchStudyStatsUseCase: FetchStudyStatsUseCase {
    let repository: LearningHistoryRepository

    @concurrent func execute(now: Date) async throws -> StudyStats {
        let records = try await repository.fetchStatsRecords()
        try Task.checkCancellation()
        return StudyStats(records: records, now: now)
    }
}
