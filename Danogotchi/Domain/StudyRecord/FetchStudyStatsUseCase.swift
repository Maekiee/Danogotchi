import Foundation

protocol FetchStudyStatsUseCase {
    func execute(now: Date, calendar: Calendar) async throws -> StudyStats
}

final class DefaultFetchStudyStatsUseCase: FetchStudyStatsUseCase {
    private let repository: LearningHistoryRepository

    init(repository: LearningHistoryRepository) {
        self.repository = repository
    }

    func execute(now: Date, calendar: Calendar) async throws -> StudyStats {
        let records = try await repository.fetchStatsRecords()
        try Task.checkCancellation()
        return StudyStats(records: records, now: now, calendar: calendar)
    }
}
