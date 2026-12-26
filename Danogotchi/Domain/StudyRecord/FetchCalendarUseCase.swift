import Foundation

public protocol FetchCalendarUseCase: Sendable {
    func execute(now: Date, calendar: Calendar) async throws -> StudyCalendar
}

public struct DefaultFetchCalendarUseCase: FetchCalendarUseCase {
    let repository: LearningHistoryRepository

    public init(repository: LearningHistoryRepository) {
        self.repository = repository
    }

    @concurrent public func execute(now: Date, calendar: Calendar) async throws -> StudyCalendar {
        let histories = try await repository.fetchAllHistory()
        try Task.checkCancellation()
        return StudyCalendar(histories: histories, now: now, calendar: calendar)
    }
}
