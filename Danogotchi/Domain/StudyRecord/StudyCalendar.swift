import Foundation

/// 캘린더 날짜별 학습 집계
struct StudyCalendar: Equatable, Sendable {
    struct Day: Equatable, Sendable {
        let date: Date
        let words: [VocabStats]
        let answerCount: Int
        let correctCount: Int
        let quizCount: Int

        var accuracyPercent: Int { LearningStats(correct: correctCount, total: answerCount).accuracyPercent }

        var level: Int {
            switch words.count {
            case 0: 0
            case 1...20: 1
            case 21...40: 2
            case 41...60: 3
            default: 4
            }
        }
    }

    let now: Date
    let calendar: Calendar
    let days: [Date: Day]
    let streak: Int

    var studiedDayCount: Int { days.count }
    var today: Date { calendar.startOfDay(for: now) }
    var currentMonth: Date { month(of: now) }

    func month(of date: Date) -> Date {
        calendar.dateInterval(of: .month, for: date)?.start ?? calendar.startOfDay(for: date)
    }

    /// 해당 월의 학습 기록 유무
    func hasRecords(inMonth month: Date) -> Bool {
        guard let interval = calendar.dateInterval(of: .month, for: month) else {
            return days.keys.contains { self.month(of: $0) == month }
        }
        return days.keys.contains { $0 >= interval.start && $0 < interval.end }
    }

    var oldestMonth: Date {
        let year = calendar.component(.year, from: now) - 4
        return calendar.date(from: DateComponents(year: year, month: 1, day: 1)) ?? currentMonth
    }
}

extension StudyCalendar {
    init(histories: [LearningHistory], now: Date, calendar: Calendar) {
        let rows = histories.filter { $0.createAt <= now }
        let grouped = Dictionary(grouping: rows) { calendar.startOfDay(for: $0.createAt) }
        let days = Dictionary(uniqueKeysWithValues: grouped.map { date, answers in
            (date, Day(
                date: date, words: answers.vocabStats(), answerCount: answers.count,
                correctCount: answers.filter(\.isCorrect).count,
                quizCount: Set(answers.compactMap(\.sessionId)).count
            ))
        })
        self.init(now: now, calendar: calendar, days: days,
                  streak: Self.streak(days: Set(days.keys), now: now, calendar: calendar))
    }

    /// 연속 학습일 계산, 오늘 기록이 없으면 어제부터 집계
    private static func streak(days: Set<Date>, now: Date, calendar: Calendar) -> Int {
        // 하루 전의 시작 시각, 서머타임 대응
        func previous(_ date: Date) -> Date? {
            calendar.date(byAdding: .day, value: -1, to: date).map { calendar.startOfDay(for: $0) }
        }
        var day = calendar.startOfDay(for: now)
        if !days.contains(day), let yesterday = previous(day) { day = yesterday }
        var count = 0
        while days.contains(day) {
            count += 1
            guard let earlier = previous(day) else { break }
            day = earlier
        }
        return count
    }
}
