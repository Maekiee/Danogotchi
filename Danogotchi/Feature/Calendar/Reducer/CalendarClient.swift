import ComposableArchitecture
import Foundation

@DependencyClient
struct CalendarClient {
    var fetch: @Sendable (_ now: Date, _ calendar: Calendar) async throws -> StudyCalendar
    var reportError: @Sendable (_ error: Error) -> Void
}

extension CalendarClient: TestDependencyKey {
    static let testValue = Self()
}

extension DependencyValues {
    var calendarClient: CalendarClient {
        get { self[CalendarClient.self] }
        set { self[CalendarClient.self] = newValue }
    }
}
