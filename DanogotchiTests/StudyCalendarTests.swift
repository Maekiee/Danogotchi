@testable import Danogotchi
import Foundation
import Testing

final class StudyCalendarTests {
    private let calendar = statsCalendar()
    private let now = statsDate()

    @Test func levelBoundariesUseUniqueWordCount() throws {
        let word = try #require([makeQuizAnswer(makeQuizWords(1)[0], createAt: now).history].vocabStats().first)
        let levels = [0, 1, 20, 21, 40, 41, 60, 61].map { count in
            StudyCalendar.Day(date: now, words: Array(repeating: word, count: count),
                              answerCount: count, correctCount: count, quizCount: 1).level
        }
        #expect(levels == [0, 1, 1, 2, 2, 3, 3, 4])
    }

    @Test func sameWordOnSameDayCountsOnceAndSumsAnswers() throws {
        let words = makeQuizWords(2)
        let first = QuizSession(id: UUID(), startedAt: now, questionCount: 3)
        let second = QuizSession(id: UUID(), startedAt: now, questionCount: 1)
        var rows = [
            makeQuizAnswer(words[0], createAt: now, session: first).history,
            makeQuizAnswer(words[0], createAt: now, session: first).history,
            makeQuizAnswer(words[0], isCorrect: false, createAt: now, session: first).history,
            makeQuizAnswer(words[1], createAt: now, session: second).history
        ]
        rows.append(LearningHistory(id: UUID(), vocabId: words[1].id, isCorrect: false, createAt: now))
        let day = try #require(aggregate(rows).days[calendar.startOfDay(for: now)])
        #expect(day.words.count == 2)
        #expect(day.answerCount == 5)
        #expect(day.correctCount == 3)
        #expect(day.quizCount == 2)
        #expect(day.words.first?.id == words[0].id)
        #expect(day.words.first?.total == 3)
        #expect(day.level == 1)
    }

    @Test func midnightSplitsDaysInCalendarTimeZone() {
        let word = makeQuizWords(1)[0]
        let beforeMidnight = statsDate(2026, 9, 25, 23).addingTimeInterval(3599)
        let afterMidnight = statsDate(2026, 9, 26, 0)
        let rows = [beforeMidnight, afterMidnight].map { makeQuizAnswer(word, createAt: $0).history }
        let seoul = aggregate(rows)
        #expect(Set(seoul.days.keys) == [statsDate(2026, 9, 25, 0), statsDate(2026, 9, 26, 0)])
        // 서울 자정 전후가 UTC로는 같은 날
        let utc = StudyCalendar(histories: rows, now: now, calendar: statsCalendar("UTC"))
        #expect(utc.days.count == 1)
        #expect(utc.days.values.first?.answerCount == 2)
    }

    /// 기록 유무와 상관없이 현재 연도 포함 최근 5개 연도의 1월
    @Test func oldestMonthIsJanuaryOfFourYearsBack() {
        let word = makeQuizWords(1)[0]
        let stats = aggregate([makeQuizAnswer(word, createAt: statsDate(2026, 5, 11)).history])
        #expect(stats.oldestMonth == statsDate(2022, 1, 1, 0))
        #expect(stats.currentMonth == statsDate(2026, 9, 1, 0))

        let empty = aggregate([])
        #expect(empty.oldestMonth == statsDate(2022, 1, 1, 0))
        #expect(empty.days.isEmpty)
        #expect(empty.streak == 0)
        #expect(empty.studiedDayCount == 0)
    }

    @Test func futureRecordsAreExcluded() {
        let word = makeQuizWords(1)[0]
        let stats = aggregate([makeQuizAnswer(word, createAt: now).history,
                               makeQuizAnswer(word, createAt: now.addingTimeInterval(1)).history,
                               makeQuizAnswer(word, createAt: statsDate(2026, 10, 1)).history])
        #expect(stats.studiedDayCount == 1)
        #expect(stats.days[calendar.startOfDay(for: now)]?.answerCount == 1)
    }

    /// FetchStudyStatsUseCase 연속일 테스트를 옮겨 옴
    @Test func streakAllowsUnstudiedTodayAndResetsAfterMissingYesterday() {
        let word = makeQuizWords(1)[0]
        var rows = [24, 25].map { makeQuizAnswer(word, createAt: statsDate(2026, 9, $0)).history }
        #expect(aggregate(rows).streak == 2)
        rows.removeLast()
        #expect(aggregate(rows).streak == 0)
        rows.append(makeQuizAnswer(word, createAt: now).history)
        #expect(aggregate(rows).streak == 1)
    }

    /// 산티아고는 2024-09-08 자정에 서머타임이 시작돼 그날이 01시에 시작한다
    @Test func streakContinuesAcrossDaylightSavingStartAtMidnight() {
        let santiago = statsCalendar("America/Santiago")
        let word = makeQuizWords(1)[0]
        let rows = [7, 8].map { makeQuizAnswer(word, createAt: statsDate(2024, 9, $0, calendar: santiago)).history }

        let result = StudyCalendar(histories: rows, now: statsDate(2024, 9, 8, 18, calendar: santiago),
                                   calendar: santiago)

        #expect(result.streak == 2)
    }

    private func aggregate(_ rows: [LearningHistory]) -> StudyCalendar {
        StudyCalendar(histories: rows, now: now, calendar: calendar)
    }
}
