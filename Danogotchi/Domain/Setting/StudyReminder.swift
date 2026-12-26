import Foundation

/// 학습 리마인더 알림 한 건과 시각·문구 규칙
public struct StudyReminder: Equatable, Sendable {
    public let id: String
    public let title: String
    public let body: String
    public let dateComponents: DateComponents
    public let repeats: Bool
}

extension StudyReminder {
    static let dailyHours = [8, 18]
    static let inactivityHour = 13
    static let inactivityDays = 1

    private enum Identifier {
        static func daily(hour: Int) -> String { "studyReminder.daily.\(hour)" }
        static let inactivity = "studyReminder.inactivity"
    }

    static let allIdentifiers = dailyHours.map(Identifier.daily(hour:)) + [Identifier.inactivity]

    /// 예약할 알림 전체, 학습 이력이 없으면 미학습 알림 제외
    static func all(
        lastStudiedAt: Date?,
        now: Date,
        calendar: Calendar = .current
    ) -> [StudyReminder] {
        var reminders = dailyReminders

        guard let lastStudiedAt,
              let due = calendar.date(byAdding: .day, value: inactivityDays, to: lastStudiedAt),
              let fireDate = calendar.nextDate(
                  after: max(due, now),
                  matching: DateComponents(hour: inactivityHour, minute: 0),
                  matchingPolicy: .nextTime
              ) else { return reminders }

        reminders.append(inactivity(at: fireDate, calendar: calendar))
        return reminders
    }

    private static var dailyReminders: [StudyReminder] {
        dailyHours.map { hour in
            StudyReminder(
                id: Identifier.daily(hour: hour),
                title: String(localized: "오늘의 단어 학습"),
                body: String(localized: "잠깐 시간 내서 단어 몇 개만 외워볼까요?"),
                dateComponents: DateComponents(hour: hour, minute: 0),
                repeats: true
            )
        }
    }

    /// 지정 시각에 한 번 울리는 미학습 알림
    private static func inactivity(at fireDate: Date, calendar: Calendar) -> StudyReminder {
        StudyReminder(
            id: Identifier.inactivity,
            title: String(localized: "다노가 기다려요"),
            body: String(localized: "어제 학습을 쉬었어요. 단어장을 열어볼까요?"),
            dateComponents: calendar.dateComponents(
                [.year, .month, .day, .hour, .minute],
                from: fireDate
            ),
            repeats: false
        )
    }
}
