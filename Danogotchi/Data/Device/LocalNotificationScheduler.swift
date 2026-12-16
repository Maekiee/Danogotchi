import Foundation
import OSLog
import UserNotifications

/// 로컬 알림 예약, 같은 identifier는 기존 예약 대체
final class LocalNotificationScheduler: LocalNotificationScheduling {
    /// 취소가 알림 서비스 응답을 동기로 기다려 앱 시작을 막으므로 메인 밖에서 처리, 인스턴스가 여러 개여도 취소→예약 순서가 섞이지 않게 공유
    private static let queue = DispatchQueue(label: "LocalNotificationScheduler")

    func schedule(_ reminder: StudyReminder) {
        // Sendable이 아닌 알림 객체를 큐 안에서 만들어 스레드를 넘기지 않음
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
