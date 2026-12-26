import Foundation

@MainActor
public protocol RefreshStudyReminderUseCase: Sendable {
    /// 현재 설정과 마지막 학습 시각으로 다시 예약
    func execute() throws
}

public struct DefaultRefreshStudyReminderUseCase: RefreshStudyReminderUseCase {
    let userSettings: UserSettingsRepository
    let learningHistoryRepository: LearningHistoryRepository
    let scheduler: LocalNotificationScheduling
    let now: @Sendable () -> Date

    public init(
        userSettings: UserSettingsRepository,
        learningHistoryRepository: LearningHistoryRepository,
        scheduler: LocalNotificationScheduling,
        now: @escaping @Sendable () -> Date
    ) {
        self.userSettings = userSettings
        self.learningHistoryRepository = learningHistoryRepository
        self.scheduler = scheduler
        self.now = now
    }

    public func execute() throws {
        let isEnabled = userSettings.isStudyReminderEnabled
        let lastStudiedAt = isEnabled ? try learningHistoryRepository.fetchLatestHistory()?.createAt : nil
        scheduler.rescheduleStudyReminders(isEnabled: isEnabled, lastStudiedAt: lastStudiedAt, now: now())
    }
}
