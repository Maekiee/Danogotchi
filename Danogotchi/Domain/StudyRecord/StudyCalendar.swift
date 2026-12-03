import Foundation

// 캘린더 날짜별 학습 집계, 잔디 53주·달력 6행은 뷰가 days에서 꺼낸다
struct StudyCalendar: Equatable, Sendable {
    struct Day: Equatable, Sendable {
        let date: Date
        let words: [VocabStats]
        let answerCount: Int
        let correctCount: Int
        let quizCount: Int

        // 잔디·달력 공통 농도 구간 (고유 단어 수)
        var level: Int {
            switch words.count {
            case 0: return 0
            case 1...20: return 1
            case 21...40: return 2
            case 41...60: return 3
            default: return 4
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

    /// 그 달에 기록이 있는지 — 화면을 그릴 때마다 불려 달 구간을 한 번만 계산한다
    func hasRecords(inMonth month: Date) -> Bool {
        guard let interval = calendar.dateInterval(of: .month, for: month) else {
            return days.keys.contains { self.month(of: $0) == month }
        }
        return days.keys.contains { $0 >= interval.start && $0 < interval.end }
    }

    // 이동 가능한 가장 이른 달: 현재 연도 포함 최근 5개 연도의 1월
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

    // 오늘 기록이 없으면 어제부터 센다
    private static func streak(days: Set<Date>, now: Date, calendar: Calendar) -> Int {
        // 하루 전도 그날 시작 시각으로 맞춘다 — 자정에 서머타임이 바뀌는 시간대는 날마다 시작 시각이 다르다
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
