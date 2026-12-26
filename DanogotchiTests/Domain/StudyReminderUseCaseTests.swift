import ConcurrencyExtras
@testable import Domain
@testable import DomainTesting
import Foundation
import Testing

@MainActor
final class StudyReminderUseCaseTests {
    private enum Event: Equatable {
        case cancel([String])
        case schedule(StudyReminder)
    }

    private let studiedAt = hoursAgo(1)
    private let settings = FakeUserSettingsRepository()
    private let analytics = MockAnalyticsTracking(trackHandler: { _ in })
    private let events = LockIsolated<[Event]>([])

    @Test(arguments: [true, false])
    func enablingCancelsEverythingThenSchedulesFromLastStudy(hasStudied: Bool) throws {
        settings.isStudyReminderEnabled = false

        try makeSet(histories: makeHistories(hasStudied: hasStudied)).execute(isEnabled: true)

        #expect(DefaultFetchStudyReminderSettingUseCase(userSettings: settings).execute())
        #expect(events.value == expectedEvents(hasStudied: hasStudied))
        #expect(events.value.count == (hasStudied ? 4 : 3))
    }

    @Test func disablingPersistsAndOnlyCancelsWithoutReadingHistory() throws {
        try makeSet(histories: MockLearningHistoryRepository()).execute(isEnabled: false)

        #expect(!settings.isStudyReminderEnabled)
        #expect(events.value == [.cancel(StudyReminder.allIdentifiers)])
    }

    @Test func historyReadFailureKeepsSettingAndReminders() {
        settings.isStudyReminderEnabled = false
        let histories = MockLearningHistoryRepository(fetchLatestHistoryHandler: { throw CocoaError(.fileReadUnknown) })

        #expect(throws: CocoaError.self) { try makeSet(histories: histories).execute(isEnabled: true) }

        #expect(!settings.isStudyReminderEnabled)
        #expect(events.value.isEmpty)
        #expect(analytics.trackCalls.value.isEmpty)
    }

    @Test func toggleIsTracked() throws {
        let useCase = makeSet(histories: makeHistories(hasStudied: false))

        try useCase.execute(isEnabled: true)
        try useCase.execute(isEnabled: false)

        #expect(analytics.trackCalls.value == [
            .studyReminderToggled(isEnabled: true),
            .studyReminderToggled(isEnabled: false)
        ])
    }

    @Test func refreshWhileDisabledOnlyCancels() throws {
        settings.isStudyReminderEnabled = false

        try makeRefresh(histories: MockLearningHistoryRepository()).execute()

        #expect(events.value == [.cancel(StudyReminder.allIdentifiers)])
    }

    @Test func refreshWhileEnabledReschedulesFromLastStudy() throws {
        try makeRefresh(histories: makeHistories(hasStudied: true)).execute()

        #expect(events.value == expectedEvents(hasStudied: true))
    }

    private var scheduler: MockLocalNotificationScheduling {
        MockLocalNotificationScheduling(
            scheduleHandler: { [events] reminder in events.withValue { $0.append(.schedule(reminder)) } },
            cancelHandler: { [events] ids in events.withValue { $0.append(.cancel(ids)) } }
        )
    }

    private func makeHistories(hasStudied: Bool) -> MockLearningHistoryRepository {
        let latest = hasStudied ? makeQuizAnswer(.mock(), createAt: studiedAt).history : nil
        return MockLearningHistoryRepository(fetchLatestHistoryHandler: { latest })
    }

    private func makeSet(histories: MockLearningHistoryRepository) -> DefaultSetStudyReminderUseCase {
        DefaultSetStudyReminderUseCase(
            userSettings: settings, learningHistoryRepository: histories,
            scheduler: scheduler, analytics: analytics, now: { testBase }
        )
    }

    private func makeRefresh(histories: MockLearningHistoryRepository) -> DefaultRefreshStudyReminderUseCase {
        DefaultRefreshStudyReminderUseCase(
            userSettings: settings, learningHistoryRepository: histories, scheduler: scheduler, now: { testBase }
        )
    }

    /// 같은 기준 시각으로 정책이 돌려주는 알림, 시각까지 비교
    private func expectedEvents(hasStudied: Bool) -> [Event] {
        [.cancel(StudyReminder.allIdentifiers)]
            + StudyReminder.all(lastStudiedAt: hasStudied ? studiedAt : nil, now: testBase).map { .schedule($0) }
    }
}
