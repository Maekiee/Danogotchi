import ComposableArchitecture
import Domain
import Foundation

@DependencyClient
public struct CalendarClient: Sendable {
    public var fetch: @Sendable () async throws -> StudyCalendar
    public var reportError: @Sendable (_ error: Error) -> Void
}

extension CalendarClient: TestDependencyKey {
    public static let testValue = Self()
}

extension CalendarClient {
    public static func live(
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
    public var calendarClient: CalendarClient {
        get { self[CalendarClient.self] }
        set { self[CalendarClient.self] = newValue }
    }
}
