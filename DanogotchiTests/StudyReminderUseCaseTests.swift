import CoreData
@testable import Danogotchi
import Foundation
import Testing

@MainActor
final class StudyReminderUseCaseTests {
    private let now = testBase
    private let studiedAt = hoursAgo(1)

    private enum Event: Equatable {
        case cancel([String])
        case schedule(StudyReminder)
    }

    private final class RecordingNotificationScheduler: LocalNotificationScheduling {
        private(set) var events: [Event] = []
        func schedule(_ reminder: StudyReminder) { events.append(.schedule(reminder)) }
        func cancel(ids: [String]) { events.append(.cancel(ids)) }
    }

    private struct SUT {
        let useCase: DefaultStudyReminderUseCase
        let settings: TestUserSettings
        let scheduler: RecordingNotificationScheduler
        let context: NSManagedObjectContext
        let analytics: SpyAnalyticsTracker
    }

    private func makeSUT(enabled: Bool) -> SUT {
        let context = makeInMemoryContext()
        let settings = TestUserSettings()
        settings.isStudyReminderEnabled = enabled
        let scheduler = RecordingNotificationScheduler()
        let analytics = SpyAnalyticsTracker()
        let useCase = DefaultStudyReminderUseCase(
            userSettings: settings,
            learningHistoryRepository: DefaultLearningHistoryRepository(context: context),
            scheduler: scheduler,
            analytics: analytics,
            now: { [now] in now }
        )
        return SUT(useCase: useCase, settings: settings, scheduler: scheduler, context: context, analytics: analytics)
    }

    private func recordStudy(in context: NSManagedObjectContext) throws {
        let word = try DefaultVocabRepository(context: context).createVocab(vocab: "apple", meaning: "사과")
        try DefaultLearningHistoryRepository(context: context).addHistory(makeQuizAnswer(word, createAt: studiedAt))
    }

    /// 같은 기준 시각으로 정책이 돌려주는 알림 — 시각까지 비교한다
    private func expectedSchedules(studied: Bool) -> [Event] {
        StudyReminder.all(lastStudiedAt: studied ? studiedAt : nil, now: now).map { .schedule($0) }
    }

    @Test func enablingCancelsEverythingThenSchedulesDailyAndInactivityWhenStudied() throws {
        let sut = makeSUT(enabled: false)
        try recordStudy(in: sut.context)

        try sut.useCase.setEnabled(true)

        #expect(sut.settings.isStudyReminderEnabled)
        #expect(sut.useCase.isEnabled)
        #expect(sut.scheduler.events == ([.cancel(StudyReminder.allIdentifiers)] + expectedSchedules(studied: true)))
        #expect(sut.scheduler.events.count == 4)
    }

    @Test func enablingWithoutHistorySchedulesOnlyDailyReminders() throws {
        let sut = makeSUT(enabled: false)

        try sut.useCase.setEnabled(true)

        #expect(sut.scheduler.events == ([.cancel(StudyReminder.allIdentifiers)] + expectedSchedules(studied: false)))
        #expect(sut.scheduler.events.count == 3)
    }

    @Test func disablingPersistsAndOnlyCancels() throws {
        let sut = makeSUT(enabled: true)
        try recordStudy(in: sut.context)

        try sut.useCase.setEnabled(false)

        #expect(!sut.settings.isStudyReminderEnabled)
        #expect(sut.scheduler.events == [.cancel(StudyReminder.allIdentifiers)])
    }

    @Test func setEnabledTracksToggleButRefreshDoesNot() throws {
        let sut = makeSUT(enabled: false)

        try sut.useCase.setEnabled(true)
        try sut.useCase.refresh()
        try sut.useCase.setEnabled(false)

        #expect(sut.analytics.events == [
            .studyReminderToggled(isEnabled: true),
            .studyReminderToggled(isEnabled: false)
        ])
    }

    @Test func refreshWhileDisabledOnlyCancels() throws {
        let sut = makeSUT(enabled: false)

        try sut.useCase.refresh()

        #expect(sut.scheduler.events == [.cancel(StudyReminder.allIdentifiers)])
    }

    @Test func refreshWhileEnabledReschedulesFromLastStudy() throws {
        let sut = makeSUT(enabled: true)
        try recordStudy(in: sut.context)

        try sut.useCase.refresh()

        #expect(sut.scheduler.events == ([.cancel(StudyReminder.allIdentifiers)] + expectedSchedules(studied: true)))
    }
}
