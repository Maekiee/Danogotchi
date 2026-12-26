#if DEBUG
    import Domain
    import Foundation
    import IssueReporting

    struct MockLocalNotificationScheduling: LocalNotificationScheduling {
        var scheduleHandler: @Sendable (StudyReminder) -> Void = { _ in
            reportIssue("LocalNotificationScheduling.schedule is unimplemented")
        }

        var cancelHandler: @Sendable ([String]) -> Void = { _ in
            reportIssue("LocalNotificationScheduling.cancel is unimplemented")
        }

        func schedule(_ reminder: StudyReminder) {
            scheduleHandler(reminder)
        }

        func cancel(ids: [String]) {
            cancelHandler(ids)
        }
    }
#endif
