import Foundation
import UserNotifications
import OSLog

/// 로컬 알림 예약, 같은 identifier는 기존 예약 대체
final class LocalNotificationScheduler: LocalNotificationScheduling {
    private let center = UNUserNotificationCenter.current()

    func schedule(_ reminder: StudyReminder) {
        let content = UNMutableNotificationContent()
        content.title = reminder.title
        content.body = reminder.body
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: reminder.id,
            content: content,
            trigger: UNCalendarNotificationTrigger(
                dateMatching: reminder.dateComponents,
                repeats: reminder.repeats
            )
        )

        center.add(request) { error in
            if let error {
                AppLogger.push.error("로컬 알림 예약 실패: \(String(describing: error), privacy: .public)")
                CrashReporter.record(error)
            }
        }
    }

    func cancel(ids: [String]) {
        CrashReporter.log("reminder: reschedule")
        center.removePendingNotificationRequests(withIdentifiers: ids)
    }
}
