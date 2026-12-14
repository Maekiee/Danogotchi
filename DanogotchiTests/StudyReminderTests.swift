@testable import Danogotchi
import Foundation
import Testing

final class StudyReminderTests {
    private let calendar = Calendar(identifier: .gregorian)

    private func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        let components = DateComponents(
            calendar: calendar, year: year, month: month, day: day, hour: hour, minute: minute
        )
        return calendar.date(from: components) ?? Date(timeIntervalSince1970: 0)
    }

    @Test("학습 이력이 없으면 매일 알림 두 건만 예약한다") func schedulesOnlyTwoDailyRemindersWithoutHistory() {
        let reminders = StudyReminder.all(
            lastStudiedAt: nil,
            now: date(2026, 8, 26, 10),
            calendar: calendar
        )

        #expect(reminders.count == 2)
        #expect(reminders.map(\.dateComponents.hour) == [8, 18])
        #expect(reminders.allSatisfy { $0.repeats })
        // 반복 알림이므로 날짜는 지정하지 않는다
        #expect(reminders.allSatisfy { $0.dateComponents.day == nil })
    }

    @Test("마지막 학습 하루 뒤 13시에 미학습 알림을 예약한다") func schedulesMissedStudyReminderAt13OneDayAfterLastStudy() {
        let reminders = StudyReminder.all(
            lastStudiedAt: date(2026, 8, 26, 9),
            now: date(2026, 8, 26, 10),
            calendar: calendar
        )

        #expect(reminders.count == 3)

        let inactivity = reminders[2].dateComponents
        #expect(inactivity.year == 2026)
        #expect(inactivity.month == 8)
        #expect(inactivity.day == 27)
        #expect(inactivity.hour == StudyReminder.inactivityHour)
        #expect(!reminders[2].repeats)
    }

    @Test("마지막 학습이 오래 전이면 과거가 아닌 다음 13시에 예약한다") func schedulesNext13InsteadOfPastWhenLastStudyIsOld() {
        // 발화 기준일(8/11)이 이미 지났다 — 지금(8/26 15시) 이후의 다음 13시인 8/27로 잡혀야 한다
        let reminders = StudyReminder.all(
            lastStudiedAt: date(2026, 8, 10, 9),
            now: date(2026, 8, 26, 15),
            calendar: calendar
        )

        let inactivity = reminders[2].dateComponents
        #expect(inactivity.month == 8)
        #expect(inactivity.day == 27)
        #expect(inactivity.hour == StudyReminder.inactivityHour)
    }

    @Test("모든 알림의 시각과 식별자가 겹치지 않는다") func allReminderTimesAndIdentifiersAreUnique() {
        let hours = StudyReminder.dailyHours + [StudyReminder.inactivityHour]
        #expect(Set(hours).count == hours.count)

        let reminders = StudyReminder.all(
            lastStudiedAt: date(2026, 8, 26, 9),
            now: date(2026, 8, 26, 10),
            calendar: calendar
        )

        #expect(Set(reminders.map(\.id)).count == reminders.count)
        #expect(Set(reminders.map(\.id)) == Set(StudyReminder.allIdentifiers))
    }
}
