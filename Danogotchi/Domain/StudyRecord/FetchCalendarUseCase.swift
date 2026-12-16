import Foundation

protocol FetchCalendarUseCase: Sendable {
    @concurrent func execute(now: Date, calendar: Calendar) async throws -> StudyCalendar
}

final class DefaultFetchCalendarUseCase: FetchCalendarUseCase {
    private let repository: LearningHistoryRepository

    init(repository: LearningHistoryRepository) {
        self.repository = repository
    }

    @concurrent func execute(now: Date, calendar: Calendar) async throws -> StudyCalendar {
        let records = try await repository.fetchStatsRecords()
        try Task.checkCancellation()
        return StudyCalendar(histories: records.histories, now: now, calendar: calendar)
    }
}
