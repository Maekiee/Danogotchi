import Foundation

protocol FetchCalendarUseCase: Sendable {
    func execute(now: Date, calendar: Calendar) async throws -> StudyCalendar
}

struct DefaultFetchCalendarUseCase: FetchCalendarUseCase {
    let repository: LearningHistoryRepository

    @concurrent func execute(now: Date, calendar: Calendar) async throws -> StudyCalendar {
        let histories = try await repository.fetchAllHistory()
        try Task.checkCancellation()
        return StudyCalendar(histories: histories, now: now, calendar: calendar)
    }
}
