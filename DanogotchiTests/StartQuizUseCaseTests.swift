@testable import Danogotchi
import Foundation
import Testing

@MainActor
final class StartQuizUseCaseTests {
    @Test func startWithoutActiveBookHasNoWords() async throws {
        guard case .noWords = try await startQuiz(wordCount: nil) else {
            Issue.record("No active book")
            return
        }
    }

    @Test func startWithEmptyActiveBookHasNoWords() async throws {
        guard case .noWords = try await startQuiz(wordCount: 0) else {
            Issue.record("Empty book")
            return
        }
    }

    @Test func startWithThreeWordsIsNotEnough() async throws {
        guard case .notEnoughWords = try await startQuiz(wordCount: 3) else {
            Issue.record("Three words cannot start")
            return
        }
    }

    @Test func startWithFourWordsBuildsQuizOfDistinctWords() async throws {
        guard case let .success(quiz) = try await startQuiz(wordCount: 4) else {
            Issue.record("Four words must start")
            return
        }
        #expect(quiz.words.count == 4)
        #expect(Set(quiz.words.map(\.id)).count == 4)
    }

    @Test func successTracksQuizStartedWithWordCount() async throws {
        let analytics = SpyAnalyticsTracker()
        _ = try await startQuiz(wordCount: 4, analytics: analytics)
        #expect(analytics.events == [.quizStarted(wordCount: 4)])
    }

    @Test func notEnoughWordsDoesNotTrack() async throws {
        let analytics = SpyAnalyticsTracker()
        _ = try await startQuiz(wordCount: 3, analytics: analytics)
        #expect(analytics.events.isEmpty)
    }

    /// wordCount가 nil이면 활성 단어장 없이 시작
    private func startQuiz(wordCount: Int?, analytics: AnalyticsTracking = NoopAnalyticsTracker()) async throws -> StartQuizResult {
        let context = makeInMemoryContext()
        let books = DefaultVocabBookRepository(context: context)
        if let wordCount {
            let book = try books.createBook(title: "my", bookType: .myBook, level: nil)
            try books.setActive(id: book.id, isActive: true)
            for word in makeQuizWords(wordCount) { _ = try books.addVocab(bookId: book.id, from: word) }
        }
        return try await DefaultStartQuizUseCase(vocabBookRepository: books,
                                                 learningHistoryRepository: DefaultLearningHistoryRepository(context: context),
                                                 analytics: analytics).execute()
    }

    @Test func startCombinesEveryLearningBookAndCountsWithoutSavedCopies() async throws {
        let context = makeInMemoryContext()
        let books = DefaultVocabBookRepository(context: context)
        let travel = try books.createBook(title: "travel", bookType: .travel, level: .a1)
        let myBook = try books.createBook(title: "my", bookType: .myBook, level: nil)
        _ = try books.createBook(title: "life", bookType: .life, level: .a1)
        let travelWords = try (0..<2).map {
            try books.addVocab(bookId: travel.id, word: "travel\($0)", meaning: "여행\($0)",
                               bookType: .travel, level: .a1, partOfSpeech: .noun)
        }
        _ = try books.addVocab(bookId: myBook.id, from: travelWords[0])
        let ownWord = try books.addVocab(bookId: myBook.id, word: "own", meaning: "내 단어",
                                         bookType: .myBook, level: nil, partOfSpeech: .noun)
        try books.setActive(id: travel.id, isActive: true)
        try books.setActive(id: myBook.id, isActive: true)
        let useCase = DefaultStartQuizUseCase(vocabBookRepository: books,
                                              learningHistoryRepository: DefaultLearningHistoryRepository(context: context),
                                              analytics: NoopAnalyticsTracker())

        // 저장 복사본은 원본과 같은 단어라 세지 않는다 — 3개
        guard case .notEnoughWords = try await useCase.execute() else {
            Issue.record("Copies must not count")
            return
        }

        _ = try books.addVocab(bookId: myBook.id, word: "more", meaning: "더", bookType: .myBook, level: nil, partOfSpeech: .noun)
        guard case let .success(quiz) = try await useCase.execute() else {
            Issue.record("Four combined words must start")
            return
        }
        #expect(quiz.words.count == 4)
        #expect(Set(quiz.words.map(\.id)).isSuperset(of: Set(travelWords.map(\.id) + [ownWord.id])))
    }

    @Test func startCapsAtTwentyWithoutRepeatingWordsAndRetainsDistractorPool() async throws {
        let context = makeInMemoryContext()
        let books = DefaultVocabBookRepository(context: context)
        let book = try books.createBook(title: "my", bookType: .myBook, level: nil)
        for word in makeQuizWords(30) { _ = try books.addVocab(bookId: book.id, from: word) }
        try books.setActive(id: book.id, isActive: true)
        let useCase = DefaultStartQuizUseCase(vocabBookRepository: books,
                                              learningHistoryRepository: DefaultLearningHistoryRepository(context: context),
                                              analytics: NoopAnalyticsTracker())
        guard case let .success(quiz) = try await useCase.execute() else {
            Issue.record("Expected quiz")
            return
        }
        #expect(quiz.words.count == 20)
        #expect(Set(quiz.words.map(\.id)).count == 20)
        #expect(quiz.allWord.count == 30)
        #expect(Set(quiz.words.map(\.id)).isSubset(of: Set(quiz.allWord.map(\.id))))
    }

    /// 학습 이력이 선택에 쓰이는지: 21개 중 혼자 이력이 있는 단어는 어떤 후보에게도 져서 뽑히지 않는다
    @Test func startAboveTwentyLeavesOutTheOnlyStudiedWord() async throws {
        let context = makeInMemoryContext()
        let books = DefaultVocabBookRepository(context: context)
        let book = try books.createBook(title: "my", bookType: .myBook, level: nil)
        for word in makeQuizWords(21) { _ = try books.addVocab(bookId: book.id, from: word) }
        try books.setActive(id: book.id, isActive: true)
        let studied = try #require(books.readActiveBooks().learningVocabs.first)
        let history = DefaultLearningHistoryRepository(context: context)
        try history.addHistory(makeQuizAnswer(studied))
        let useCase = DefaultStartQuizUseCase(
            vocabBookRepository: books,
            learningHistoryRepository: history,
            analytics: NoopAnalyticsTracker()
        )

        // 이력을 쓰지 않으면 매번 20/21 확률로 뽑히므로 여러 번 돌려 확인한다
        for _ in 0..<10 {
            guard case let .success(quiz) = try await useCase.execute() else {
                Issue.record("Expected quiz")
                return
            }
            #expect(quiz.words.count == 20)
            #expect(!quiz.words.contains { $0.id == studied.id })
        }
    }
}
