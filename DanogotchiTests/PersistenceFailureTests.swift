import CoreData
@testable import Danogotchi
import Foundation
import Testing

@Suite(.tags(.integration))
@MainActor
final class PersistenceFailureTests {
    @Test func failedUpdateRollsBackAndCanRetry() throws {
        let context = makeFailingSaveContext()
        let repository = DefaultVocabRepository(context: context)
        let word = try repository.createVocab(vocab: "apple", meaning: "사과")
        context.failsSave = true

        #expect(throws: Error.self) { try repository.updateVocab(id: word.id, word: "pear", meaning: nil, partOfSpeech: nil) }
        #expect(!context.hasChanges)
        #expect(try (repository.readVocab(id: word.id)?.word) == "apple")

        context.failsSave = false
        try repository.updateVocab(id: word.id, word: "pear", meaning: nil, partOfSpeech: nil)
        #expect(try (repository.readVocab(id: word.id)?.word) == "pear")
    }

    @Test func failedActivationDoesNotPublishOrChangeActiveBooks() async throws {
        let context = makeFailingSaveContext()
        let repository = DefaultVocabBookRepository(context: context)
        let first = try repository.createBook(title: "first", bookType: .travel, level: nil)
        let second = try repository.createBook(title: "second", bookType: .life, level: nil)
        try repository.setActive(id: first.id, isActive: true)
        // 실패 전에 구독을 등록해야 신호가 없었음을 확인할 수 있다
        let changes = repository.activeBookChanged
        let unexpected = TestExpectation(description: "failed activation must not publish")
        unexpected.isInverted = true
        let observation = Task { for await _ in changes { unexpected.fulfill() } }
        context.failsSave = true

        #expect(throws: Error.self) { try repository.setActive(id: second.id, isActive: true) }
        await fulfillment(of: [unexpected], timeout: 0.1)
        observation.cancel()
        #expect(!context.hasChanges)
        #expect(try (repository.readActiveBooks().map(\.id)) == [first.id])

        var retryChanges = repository.activeBookChanged.makeAsyncIterator()
        context.failsSave = false
        try repository.setActive(id: second.id, isActive: true)
        let received: Void? = await retryChanges.next()
        #expect(received != nil)
        // 학습중은 여러 권 — 기존 단어장도 그대로 학습중이다
        #expect(try (repository.readActiveBooks().map(\.id)) == [first.id, second.id])
    }

    @Test func failedExperienceSaveDoesNotAccumulateOnRetry() throws {
        let context = makeFailingSaveContext()
        let repository = DefaultPetRepository(context: context)
        _ = try repository.createPet(makePet(experience: 10))
        context.failsSave = true

        #expect(throws: Error.self) { try repository.addExperience(20) }
        #expect(!context.hasChanges)
        #expect(try (repository.readPet()?.experience) == 10)

        context.failsSave = false
        #expect(try (repository.addExperience(20)) == 30)
    }
}

extension PersistenceFailureTests {
    @Test func failedCreationLeavesNoOrphanAndRetryCreatesOneWord() throws {
        let context = makeFailingSaveContext()
        let repository = DefaultVocabRepository(context: context)
        context.failsSave = true
        #expect(throws: Error.self) { try repository.createVocab(vocab: "apple", meaning: "사과") }
        #expect(!context.hasChanges)
        #expect(try repository.readAllVocab().isEmpty)
        context.failsSave = false
        _ = try repository.createVocab(vocab: "apple", meaning: "사과")
        #expect(try (repository.readAllVocab().count) == 1)
    }

    @Test func failedDeletionRestoresWordAndRetryDeletesIt() throws {
        let context = makeFailingSaveContext()
        let repository = DefaultVocabRepository(context: context)
        let word = try repository.createVocab(vocab: "apple", meaning: "사과")
        context.failsSave = true
        #expect(throws: Error.self) { try repository.deleteVocab(id: word.id) }
        #expect(!context.hasChanges)
        #expect(try (repository.readVocab(id: word.id)) != nil)
        context.failsSave = false
        try repository.deleteVocab(id: word.id)
        #expect(try (repository.readVocab(id: word.id)) == nil)
    }

    @Test func failedHistoryRecordCanRetryWithoutChangingRewardOrDuplicatingHistory() throws {
        let context = makeFailingSaveContext()
        let words = DefaultVocabRepository(context: context)
        let word = try words.createVocab(vocab: "apple", meaning: "사과")
        let history = DefaultLearningHistoryRepository(context: context)
        let useCase = DefaultEarnExperienceUseCase(learningHistoryRepository: history,
                                                   petRepository: DefaultPetRepository(context: context),
                                                   analytics: NoopAnalyticsTracker())
        let answer = makeQuizAnswer(word)
        context.failsSave = true
        #expect(throws: Error.self) { try useCase.record(answer) }
        #expect(!context.hasChanges)
        #expect(try history.fetchAllHistory().isEmpty)
        context.failsSave = false
        #expect(try (useCase.record(answer)) == 20)
        #expect(try (history.fetchHistory(vocabId: word.id).count) == 1)
    }

    @Test func failedSeedRollsBackAndRetryCreatesExactlyOneMyBook() throws {
        let context = makeFailingSaveContext()
        context.failsSave = true
        #expect(throws: Error.self) { try DatabaseSeeder.seedIfNeeded(context: context) }
        #expect(!context.hasChanges)
        #expect(try (context.count(for: VocabBookEntity.fetchRequest())) == 0)
        context.failsSave = false
        try DatabaseSeeder.seedIfNeeded(context: context)
        try DatabaseSeeder.seedIfNeeded(context: context)
        #expect(try (context.count(for: VocabBookEntity.fetchRequest())) == 1)
    }

    @Test func failedImportLeavesNoBookOrWordsAndRetryImportsOnce() async throws {
        let context = makeFailingSaveContext()
        let books = DefaultVocabBookRepository(context: context)
        let remote = ControlledRemoteVocabBookRepository()
        let serverWords = makeServerVocabs(travelA1, words: ["airport", "depart"])
        remote.vocabs[travelA1] = serverWords
        let useCase = DefaultSetActiveBookUseCase(
            vocabBookRepository: books,
            remoteVocabBookRepository: remote,
            analytics: NoopAnalyticsTracker()
        )
        context.failsSave = true

        do {
            try await useCase.execute(key: travelA1, isActive: true, loaded: [])
            Issue.record("저장 실패를 전달해야 한다")
        } catch {}
        #expect(!context.hasChanges)
        #expect(try (context.count(for: VocabBookEntity.fetchRequest())) == 0)
        #expect(try (context.count(for: VocabEntity.fetchRequest())) == 0)

        context.failsSave = false
        try await useCase.execute(key: travelA1, isActive: true, loaded: [])
        #expect(try (books.readActiveBooks().map(\.key)) == [travelA1])
        #expect(try (context.count(for: VocabEntity.fetchRequest())) == 2)
    }

    @Test func missingWriteTargetsThrowInsteadOfReportingSuccess() {
        let context = makeFailingSaveContext()
        let words = DefaultVocabRepository(context: context)
        #expect(throws: Error.self) { try words.updateVocab(id: UUID(), word: "missing", meaning: nil, partOfSpeech: nil) }
        #expect(throws: Error.self) { try words.deleteVocab(id: UUID()) }
        #expect(throws: Error.self) { try DefaultVocabBookRepository(context: context).setActive(id: UUID(), isActive: true) }
        #expect(throws: Error.self) {
            try DefaultLearningHistoryRepository(context: context).addHistory(makeQuizAnswer(makeQuizWords(1)[0]))
        }
        #expect(throws: Error.self) { try DefaultPetRepository(context: context).addExperience(10) }
        let books = DefaultVocabBookRepository(context: context)
        #expect(throws: Error.self) { try books.addVocab(bookId: UUID(), word: "missing", meaning: "없음",
                                                         bookType: .myBook, level: nil, partOfSpeech: .noun) }
        #expect(throws: Error.self) { try books.addVocab(bookId: UUID(), from: makeQuizWords(1)[0]) }
    }
}
