import Foundation

@MainActor
public protocol SetStudyReminderUseCase: Sendable {
    /// 알림 설정 저장 후 바로 다시 예약
    func execute(isEnabled: Bool) throws
}

public struct DefaultSetStudyReminderUseCase: SetStudyReminderUseCase {
    let userSettings: UserSettingsRepository
    let learningHistoryRepository: LearningHistoryRepository
    let scheduler: LocalNotificationScheduling
    let analytics: AnalyticsTracking
    let now: @Sendable () -> Date

    public init(
        userSettings: UserSettingsRepository,
        learningHistoryRepository: LearningHistoryRepository,
        scheduler: LocalNotificationScheduling,
        analytics: AnalyticsTracking,
        now: @escaping @Sendable () -> Date
    ) {
        self.userSettings = userSettings
        self.learningHistoryRepository = learningHistoryRepository
        self.scheduler = scheduler
        self.analytics = analytics
        self.now = now
    }

    /// 학습 기록을 읽지 못하면 설정도 바꾸지 않음
    public func execute(isEnabled: Bool) throws {
        let lastStudiedAt = isEnabled ? try learningHistoryRepository.fetchLatestHistory()?.createAt : nil
        userSettings.isStudyReminderEnabled = isEnabled
        scheduler.rescheduleStudyReminders(isEnabled: isEnabled, lastStudiedAt: lastStudiedAt, now: now())
        analytics.track(.studyReminderToggled(isEnabled: isEnabled))
    }
}
