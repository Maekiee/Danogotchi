import Foundation

protocol LocalNotificationScheduling {
    func schedule(_ reminder: StudyReminder)
    func cancel(ids: [String])
}
