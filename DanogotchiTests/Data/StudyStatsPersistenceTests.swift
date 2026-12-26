import ConcurrencyExtras
@testable import Core
import CoreData
@testable import Data
@testable import Domain
@testable import DomainTesting
import Testing

@Suite(.tags(.integration))
@MainActor
final class StudyStatsPersistenceTests {
    @Test func invalidQuestionIndexAndEmptySessionDoNotInsertRows() async throws {
        let context = makeInMemoryContext()
        let word = try DefaultVocabRepository(context: context).createVocab(vocab: "apple", meaning: "사과")
        let repository = DefaultLearningHistoryRepository(context: context)
        let useCase = DefaultRecordQuizAnswerUseCase(learningHistoryRepository: repository)
        let date = Date()
        for (count, index) in [(0, 0), (2, -1), (2, 2)] {
            let session = QuizSession(id: UUID(), startedAt: date, questionCount: count)
            #expect(throws: StudyStatsDataError.invalidRecord) {
                try useCase.execute(answer: makeQuizAnswer(word, createAt: date, session: session, questionIndex: index))
            }
        }
        #expect(try await repository.fetchAllHistory().isEmpty)
        #expect(try (context.count(for: QuizSessionEntity.fetchRequest())) == 0)
    }

    @Test func groupedStatsMatchStatsFromFullHistory() async throws {
        let context = makeInMemoryContext()
        let vocabs = DefaultVocabRepository(context: context)
        let apple = try vocabs.createVocab(vocab: "apple", meaning: "사과")
        let pear = try vocabs.createVocab(vocab: "pear", meaning: "배")
        let repository = DefaultLearningHistoryRepository(context: context)
        for answer in [makeQuizAnswer(apple), makeQuizAnswer(apple, isCorrect: false), makeQuizAnswer(pear, isCorrect: false)] {
            try repository.addHistory(answer)
        }
        let counts = try await repository.fetchStatsByVocab()
        let expected = try await repository.fetchAllHistory().statsByVocab()
        #expect(counts.mapValues { [$0.correct, $0.total] } == expected.mapValues { [$0.correct, $0.total] })
        #expect(counts[apple.id].map { [$0.correct, $0.total] } == [1, 2])
    }

    @Test func identicalRetryKeepsOneAnswerAndSameReward() async throws {
        let context = makeInMemoryContext()
        let word = try DefaultVocabRepository(context: context).createVocab(vocab: "apple", meaning: "사과")
        let repository = DefaultLearningHistoryRepository(context: context)
        let useCase = DefaultRecordQuizAnswerUseCase(learningHistoryRepository: repository)
        let answer = makeQuizAnswer(word)
        #expect(try useCase.execute(answer: answer) == 20)
        #expect(try useCase.execute(answer: answer) == 20)
        #expect(try await (repository.fetchAllHistory()) == [answer.history])
        #expect(try (context.count(for: QuizSessionEntity.fetchRequest())) == 1)
    }

    @Test func conflictingQuestionAnswerAndSessionDoNotOverwriteSavedData() async throws {
        let context = makeInMemoryContext()
        let word = try DefaultVocabRepository(context: context).createVocab(vocab: "apple", meaning: "사과")
        let repository = DefaultLearningHistoryRepository(context: context)
        let answer = makeQuizAnswer(word)
        try repository.addHistory(answer)
        let sameQuestion = makeQuizAnswer(word, createAt: answer.history.createAt, session: answer.session)
        let changedAnswer = makeQuizAnswer(word, isCorrect: false, id: answer.history.id,
                                           createAt: answer.history.createAt, session: answer.session)
        let changedSession = QuizSession(id: answer.session.id, startedAt: answer.session.startedAt, questionCount: 2)
        for conflict in [sameQuestion, changedAnswer, makeQuizAnswer(word, createAt: answer.history.createAt, session: changedSession)] {
            #expect(throws: Error.self) { try repository.addHistory(conflict) }
            #expect(!context.hasChanges)
            #expect(try await (repository.fetchAllHistory()) == [answer.history])
        }
        try repository.addHistory(answer)
        #expect(try (context.count(for: QuizSessionEntity.fetchRequest())) == 1)
    }

    @Test func failedFirstSaveRollsBackBothSessionAndAnswer() async throws {
        let context = makeFailingSaveContext()
        let word = try DefaultVocabRepository(context: context).createVocab(vocab: "apple", meaning: "사과")
        let repository = DefaultLearningHistoryRepository(context: context)
        let answer = makeQuizAnswer(word)
        context.failsSave = true
        #expect(throws: Error.self) { try repository.addHistory(answer) }
        #expect(try (context.count(for: QuizSessionEntity.fetchRequest())) == 0)
        #expect(try await repository.fetchAllHistory().isEmpty)
        context.failsSave = false
        try repository.addHistory(answer)
        #expect(try await (repository.fetchAllHistory()) == [answer.history])
    }

    @Test func bookDeletionAndUnsavePreserveSnapshotAndOriginalTopic() async throws {
        let context = makeInMemoryContext()
        let books = DefaultVocabBookRepository(context: context)
        let originalBook = try books.createBook(title: "Travel", bookType: .travel, level: nil)
        let personalBook = try books.createBook(title: "My", bookType: .myBook, level: nil)
        let original = try books.addVocab(
            .mock(word: "journey", meaning: "여행", bookType: .travel), toBookId: originalBook.id
        )
        let copy = try books.addVocab(
            original.copiedToMyBook(id: UUID(), createAt: testBase), toBookId: personalBook.id
        )
        #expect(copy.originalTopic == "travel")
        let histories = DefaultLearningHistoryRepository(context: context)
        let originalAnswer = makeQuizAnswer(original)
        let copyAnswer = makeQuizAnswer(copy)
        try histories.addHistory(originalAnswer)
        try histories.addHistory(copyAnswer)
        try books.deleteBook(id: originalBook.id)
        try DefaultVocabRepository(context: context).deleteVocab(id: copy.id)
        #expect(try await (histories.fetchAllHistory().count) == 2)
        #expect(try (histories.fetchHistory(vocabId: copy.id)) == [copyAnswer.history])
        #expect(try (histories.fetchHistory(vocabId: original.id)) == [originalAnswer.history])
    }

    @Test func sessionDeletionKeepsAnswersAndAnswerDeletionKeepsSession() async throws {
        let context = makeInMemoryContext()
        let word = try DefaultVocabRepository(context: context).createVocab(vocab: "apple", meaning: "사과")
        let repository = DefaultLearningHistoryRepository(context: context)
        let session = QuizSession(id: UUID(), startedAt: Date(), questionCount: 2)
        let first = makeQuizAnswer(word, session: session, questionIndex: 0)
        let second = makeQuizAnswer(word, session: session, questionIndex: 1)
        try repository.addHistory(first)
        try repository.addHistory(second)
        try context.delete(#require(context.fetch(QuizSessionEntity.fetchRequest()).first))
        try context.saveOrRollback()
        let rows = try await repository.fetchAllHistory()
        #expect(rows.count == 2)
        #expect(rows.allSatisfy { $0.sessionId == nil })
        #expect(Set(rows.compactMap(\.questionIndex)) == [0, 1])
        #expect(rows.first?.wordSnapshot == "apple")

        let third = makeQuizAnswer(word)
        try repository.addHistory(third)
        let request = LearningHistoryEntity.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", third.history.id as CVarArg)
        try context.delete(#require(context.fetch(request).first))
        try context.saveOrRollback()
        #expect(try (context.count(for: QuizSessionEntity.fetchRequest())) == 1)
        #expect(try await (repository.fetchAllHistory().count) == 2)
    }

    @Test func commitFailureDoesNotRemoveCompletedSession() async throws {
        let context = makeFailingSaveContext()
        let pets = DefaultPetRepository(context: context)
        _ = try pets.createPet(makePet())
        let word = try DefaultVocabRepository(context: context).createVocab(vocab: "apple", meaning: "사과")
        let history = DefaultLearningHistoryRepository(context: context)
        let analytics = MockAnalyticsTracking(trackHandler: { _ in })
        let useCase = DefaultEarnExperienceUseCase(petRepository: pets, analytics: analytics)
        let earned = try DefaultRecordQuizAnswerUseCase(learningHistoryRepository: history).execute(answer: makeQuizAnswer(word))
        context.failsSave = true
        #expect(throws: Error.self) { try useCase.execute(earned: earned, correct: 1, total: 1) }
        #expect(analytics.trackCalls.value.isEmpty, "저장 실패면 퀴즈 완료를 기록하지 않는다")
        #expect(try (context.count(for: QuizSessionEntity.fetchRequest())) == 1)
        #expect(try await (history.fetchAllHistory().count) == 1)
        context.failsSave = false
        _ = try useCase.execute(earned: earned, correct: 1, total: 1)
        #expect(try await (history.fetchAllHistory().count) == 1)
    }
}
