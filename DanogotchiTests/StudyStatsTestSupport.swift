import ComposableArchitecture
@testable import Danogotchi
import Foundation

func makeQuizAnswer(_ word: Vocab, isCorrect: Bool = true, id: UUID = UUID(),
                    createAt: Date = Date(), session: QuizSession? = nil, questionIndex: Int = 0) -> QuizAnswer {
    QuizAnswer(
        id: id, word: word, isCorrect: isCorrect, createAt: createAt,
        session: session ?? QuizSession(id: UUID(), startedAt: createAt, questionCount: 1),
        questionIndex: questionIndex
    )
}

func statsCalendar(_ timeZone: String = "Asia/Seoul") -> Calendar {
    guard let zone = TimeZone(identifier: timeZone) else {
        fatalError("알 수 없는 시간대: \(timeZone)")
    }
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = zone
    return calendar
}

func statsDate(_ year: Int = 2026, _ month: Int = 9, _ day: Int = 26,
               _ hour: Int = 12, calendar: Calendar = statsCalendar()) -> Date {
    guard let date = calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour)) else {
        fatalError("만들 수 없는 날짜: \(year)-\(month)-\(day) \(hour)시")
    }
    return date
}

func makeQuizWords(_ count: Int) -> [Vocab] {
    (0..<count).map {
        Vocab(id: UUID(), word: "word\($0)", meaning: "meaning\($0)", bookType: .myBook,
              level: nil, partOfSpeech: .noun, sourceWordId: nil, createAt: testBase.addingTimeInterval(Double($0)))
    }
}

/// 같은 배열을 늘 같은 순서로 섞어 결과 State를 미리 만들 수 있다
struct FixedRandomNumberGenerator: RandomNumberGenerator {
    func next() -> UInt64 { .max }
}

/// 퀴즈 State와 Reducer가 쓰는 기본 dependency를 고정
func fixQuizDependencies(_ values: inout DependencyValues, uuid: UUIDGenerator = .incrementing) {
    values.uuid = uuid
    values.date = .constant(statsDate())
    values.withRandomNumberGenerator = WithRandomNumberGenerator(SystemRandomNumberGenerator())
}
