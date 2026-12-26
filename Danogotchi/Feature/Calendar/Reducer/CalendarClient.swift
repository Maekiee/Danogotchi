import ComposableArchitecture
import Domain
import Foundation

@DependencyClient
struct CalendarClient {
    var fetch: @Sendable () async throws -> StudyCalendar
    var reportError: @Sendable (_ error: Error) -> Void
}

extension CalendarClient: TestDependencyKey {
    static let testValue = Self()
}

extension CalendarClient {
    static func live(
        fetchCalendarUseCase: FetchCalendarUseCase,
        now: @escaping @Sendable () -> Date,
        reportError: @escaping @Sendable (Error) -> Void
    ) -> Self {
        Self(
            fetch: { try await fetchCalendarUseCase.execute(now: now(), calendar: .current) },
            reportError: reportError
        )
    }
}

extension DependencyValues {
    var calendarClient: CalendarClient {
        get { self[CalendarClient.self] }
        set { self[CalendarClient.self] = newValue }
    }
}
