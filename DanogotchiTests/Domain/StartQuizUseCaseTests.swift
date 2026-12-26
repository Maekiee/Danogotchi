import ConcurrencyExtras
@testable import Domain
@testable import DomainTesting
import Foundation
import Testing

@MainActor
final class StartQuizUseCaseTests {
    private let analytics = MockAnalyticsTracking(trackHandler: { _ in })

    @Test(arguments: [true, false])
    func startWithoutWordsHasNoWords(hasEmptyBook: Bool) async throws {
        guard case .noWords = try await makeUseCase(books: hasEmptyBook ? [makeBook([])] : []).execute() else {
            Issue.record("단어가 없으면 시작할 수 없다")
            return
        }
        #expect(analytics.trackCalls.value.isEmpty)
    }

    @Test func startWithThreeWordsIsNotEnough() async throws {
        guard case .notEnoughWords = try await makeUseCase(books: [makeBook(makeQuizWords(3))]).execute() else {
            Issue.record("단어 3개로는 시작할 수 없다")
            return
        }
        #expect(analytics.trackCalls.value.isEmpty)
    }

    /// 고를 필요가 없으면 학습 기록을 읽지 않는다
    @Test func startWithFourWordsUsesAllAndTracksWordCount() async throws {
        let words = makeQuizWords(4)
        let quiz = try await start(books: [makeBook(words)])

        #expect(quiz.words.count == 4)
        #expect(Set(quiz.words) == Set(words))
        #expect(analytics.trackCalls.value == [.quizStarted(wordCount: 4)])
    }

    @Test func startCombinesEveryLearningBookWithoutSavedCopies() async throws {
        let travel = makeServerVocabs(travelA1, words: ["airport", "depart"])
        let copy = travel[0].copiedToMyBook(id: UUID(), createAt: testBase)
        let own = makeQuizWords(2)

        guard case .notEnoughWords = try await makeUseCase(books: [makeBook(travel), makeBook([copy, own[0]])]).execute() else {
            Issue.record("저장 복사본은 세지 않는다")
            return
        }

        let quiz = try await start(books: [makeBook(travel), makeBook([copy] + own)])
        #expect(Set(quiz.words) == Set(travel + own))
    }

    @Test func startCapsAtTwentyWithoutRepeatingWordsAndRetainsDistractorPool() async throws {
        let words = makeQuizWords(30)
        let quiz = try await start(books: [makeBook(words)], stats: [:])

        #expect(quiz.words.count == 20)
        #expect(Set(quiz.words).count == 20)
        #expect(Set(quiz.words).isSubset(of: Set(words)))
        #expect(quiz.allWord == words)
        #expect(analytics.trackCalls.value == [.quizStarted(wordCount: 20)])
    }

    /// 학습 이력이 선택에 쓰이는지: 21개 중 혼자 이력이 있는 단어는 어떤 후보에게도 져서 뽑히지 않는다
    @Test func startAboveTwentyLeavesOutTheOnlyStudiedWord() async throws {
        let words = makeQuizWords(21)
        for _ in 0..<10 {
            let quiz = try await start(books: [makeBook(words)], stats: [words[0].id: LearningStats(correct: 1, total: 1)])
            #expect(Set(quiz.words) == Set(words.dropFirst()))
        }
    }

    private func makeBook(_ words: [Vocab]) -> VocabBook {
        VocabBook(
            id: UUID(), title: "book", bookType: .myBook, level: nil,
            vocabList: words, isActive: true, createAt: testBase
        )
    }

    private func start(books: [VocabBook], stats: [UUID: LearningStats]? = nil) async throws -> QuizData {
        let result = try await makeUseCase(books: books, stats: stats).execute()
        guard case let .success(quiz) = result else {
            Issue.record("퀴즈를 시작해야 한다: \(result)")
            return QuizData(words: [], allWord: [])
        }
        return quiz
    }

    /// `stats`가 nil이면 학습 기록을 읽을 때 실패로 기록
    private func makeUseCase(books: [VocabBook], stats: [UUID: LearningStats]? = nil) -> DefaultStartQuizUseCase {
        var histories = MockLearningHistoryRepository()
        if let stats { histories.fetchStatsByVocabHandler = { stats } }
        return DefaultStartQuizUseCase(
            vocabBookRepository: MockVocabBookRepository(readActiveBooksHandler: { books }),
            learningHistoryRepository: histories,
            analytics: analytics,
            makeRandomNumberGenerator: { SystemRandomNumberGenerator() }
        )
    }
}
