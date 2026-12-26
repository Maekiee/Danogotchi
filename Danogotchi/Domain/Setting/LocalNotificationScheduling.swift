import Foundation

public protocol LocalNotificationScheduling: Sendable {
    func schedule(_ reminder: StudyReminder)
    func cancel(ids: [String])
}

extension LocalNotificationScheduling {
    /// 예약된 학습 알림을 모두 지우고, 켜져 있으면 다시 예약
    func rescheduleStudyReminders(isEnabled: Bool, lastStudiedAt: Date?, now: Date) {
        cancel(ids: StudyReminder.allIdentifiers)
        guard isEnabled else { return }
        StudyReminder
            .all(lastStudiedAt: lastStudiedAt, now: now)
            .forEach { schedule($0) }
    }
}
