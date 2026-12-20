import Foundation

protocol FetchCalendarUseCase: Sendable {
    func execute(now: Date, calendar: Calendar) async throws -> StudyCalendar
}

final class DefaultFetchCalendarUseCase: FetchCalendarUseCase {
    private let repository: LearningHistoryRepository

    init(repository: LearningHistoryRepository) {
        self.repository = repository
    }

    @concurrent func execute(now: Date, calendar: Calendar) async throws -> StudyCalendar {
        let histories = try await repository.fetchAllHistory()
        try Task.checkCancellation()
        return StudyCalendar(histories: histories, now: now, calendar: calendar)
    }
}
