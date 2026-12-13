import Foundation
import OSLog
import UserNotifications

/// 로컬 알림 예약, 같은 identifier는 기존 예약 대체
final class LocalNotificationScheduler: LocalNotificationScheduling {
    private let center = UNUserNotificationCenter.current()
    /// 취소가 알림 서비스 응답을 동기로 기다려 앱 시작을 막을 수 있으므로, 메인 밖에서 취소→예약 순서대로 처리
    private let queue = DispatchQueue(label: "LocalNotificationScheduler")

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

        queue.async { [center] in
            center.add(request) { error in
                if let error {
                    AppLogger.push.error("로컬 알림 예약 실패: \(String(describing: error), privacy: .public)")
                    CrashReporter.record(error)
                }
            }
        }
    }

    func cancel(ids: [String]) {
        CrashReporter.log("reminder: reschedule")
        queue.async { [center] in
            center.removePendingNotificationRequests(withIdentifiers: ids)
        }
    }
}
