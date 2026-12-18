import Foundation
import OSLog
import UserNotifications

/// 로컬 알림 예약, 같은 identifier는 기존 예약 대체
final class LocalNotificationScheduler: LocalNotificationScheduling {
    private static let queue = DispatchQueue(label: "LocalNotificationScheduler")

    func schedule(_ reminder: StudyReminder) {
        Self.queue.async {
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

            UNUserNotificationCenter.current().add(request) { error in
                if let error {
                    AppLogger.push.error("로컬 알림 예약 실패: \(String(describing: error), privacy: .public)")
                    CrashReporter.record(error)
                }
            }
        }
    }

    func cancel(ids: [String]) {
        CrashReporter.log("reminder: reschedule")
        Self.queue.async {
            UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ids)
        }
    }
}
