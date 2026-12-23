import Foundation

@MainActor
protocol SetStudyReminderUseCase: Sendable {
    /// 알림 설정 저장 후 바로 다시 예약
    func execute(isEnabled: Bool) throws
}

struct DefaultSetStudyReminderUseCase: SetStudyReminderUseCase {
    let userSettings: UserSettingsRepository
    let learningHistoryRepository: LearningHistoryRepository
    let scheduler: LocalNotificationScheduling
    let analytics: AnalyticsTracking
    let now: @Sendable () -> Date

    /// 학습 기록을 읽지 못하면 설정도 바꾸지 않음
    func execute(isEnabled: Bool) throws {
        let lastStudiedAt = isEnabled ? try learningHistoryRepository.fetchLatestHistory()?.createAt : nil
        userSettings.isStudyReminderEnabled = isEnabled
        scheduler.rescheduleStudyReminders(isEnabled: isEnabled, lastStudiedAt: lastStudiedAt, now: now())
        analytics.track(.studyReminderToggled(isEnabled: isEnabled))
    }
}
