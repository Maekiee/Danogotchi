import Foundation

@MainActor
protocol StudyReminderUseCase: Sendable {
    nonisolated var isEnabled: Bool { get }
    /// 설정 저장 후 즉시 재예약
    func setEnabled(_ isEnabled: Bool) throws
    /// 현재 설정·마지막 학습 시각 기준 재예약
    func refresh() throws
}

final class DefaultStudyReminderUseCase: StudyReminderUseCase {
    private let userSettings: UserSettingsRepository
    private let learningHistoryRepository: LearningHistoryRepository
    private let scheduler: LocalNotificationScheduling
    private let analytics: AnalyticsTracking
    private let now: () -> Date

    init(
        userSettings: UserSettingsRepository,
        learningHistoryRepository: LearningHistoryRepository,
        scheduler: LocalNotificationScheduling,
        analytics: AnalyticsTracking,
        now: @escaping () -> Date = Date.init
    ) {
        self.userSettings = userSettings
        self.learningHistoryRepository = learningHistoryRepository
        self.scheduler = scheduler
        self.analytics = analytics
        self.now = now
    }

    nonisolated var isEnabled: Bool {
        userSettings.isStudyReminderEnabled
    }

    func setEnabled(_ isEnabled: Bool) throws {
        let lastStudiedAt = isEnabled ? try learningHistoryRepository.fetchAllHistory().last?.createAt : nil
        userSettings.isStudyReminderEnabled = isEnabled
        schedule(lastStudiedAt: lastStudiedAt)
        analytics.track(.studyReminderToggled(isEnabled: isEnabled))
    }

    func refresh() throws {
        let lastStudiedAt = userSettings.isStudyReminderEnabled ? try learningHistoryRepository.fetchAllHistory().last?.createAt : nil
        schedule(lastStudiedAt: lastStudiedAt)
    }

    private func schedule(lastStudiedAt: Date?) {
        scheduler.cancel(ids: StudyReminder.allIdentifiers)
        guard userSettings.isStudyReminderEnabled else { return }
        StudyReminder
            .all(lastStudiedAt: lastStudiedAt, now: now())
            .forEach { scheduler.schedule($0) }
    }
}
