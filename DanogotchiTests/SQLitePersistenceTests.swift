import CoreData
@testable import Danogotchi
import Testing

@Suite(.tags(.integration))
@MainActor
final class SQLitePersistenceTests {
    @Test func booksWordsHistoryAndPetSurviveStoreReopening() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("test.sqlite")
        let first = try openStore(url: url)
        let context = first.viewContext
        let books = DefaultVocabBookRepository(context: context)
        let book = try books.createBook(title: "my", bookType: .myBook, level: nil)
        let word = try books.addVocab(bookId: book.id, word: "apple", meaning: "사과",
                                      bookType: .myBook, level: nil, partOfSpeech: .noun)
        try books.setActive(id: book.id, isActive: true)
        try DefaultVocabRepository(context: context).updateVocab(id: word.id, word: "pear", meaning: "배", partOfSpeech: nil)
        try DefaultLearningHistoryRepository(context: context).addHistory(makeQuizAnswer(word))
        let pets = DefaultPetRepository(context: context)
        let pet = try #require(try pets.createPet(makePet(name: "saved", experience: 10)))
        _ = try pets.addExperience(25)
        try closeStore(first)

        let reopened = try openStore(url: url)
        defer { try? closeStore(reopened) }
        let reopenedBooks = DefaultVocabBookRepository(context: reopened.viewContext)
        #expect(try (reopenedBooks.readActiveBooks().map(\.id)) == [book.id])
        let persistedWord = try #require(reopenedBooks.fetchVocabs(inBookId: book.id).first)
        #expect(persistedWord.id == word.id)
        #expect(persistedWord.word == "pear")
        #expect(persistedWord.meaning == "배")
        let history = try DefaultLearningHistoryRepository(context: reopened.viewContext).fetchHistory(vocabId: word.id)
        #expect(history.count == 1)
        let firstHistory = try #require(history.first)
        #expect(firstHistory.isCorrect)
        let persistedPet = try #require(try DefaultPetRepository(context: reopened.viewContext).readPet())
        #expect(persistedPet.id == pet.id)
        #expect(persistedPet.name == "saved")
        #expect(persistedPet.experience == 35)
    }

    @Test func wordDeletionPreservesHistoryAfterStoreReopening() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("test.sqlite")
        let first = try openStore(url: url)
        let words = DefaultVocabRepository(context: first.viewContext)
        let word = try words.createVocab(vocab: "apple", meaning: "사과")
        try DefaultLearningHistoryRepository(context: first.viewContext).addHistory(makeQuizAnswer(word))
        try words.deleteVocab(id: word.id)
        try closeStore(first)

        let reopened = try openStore(url: url)
        defer { try? closeStore(reopened) }
        #expect(try (DefaultVocabRepository(context: reopened.viewContext).readVocab(id: word.id)) == nil)
        let history = try await DefaultLearningHistoryRepository(context: reopened.viewContext).fetchAllHistory()
        #expect(history.count == 1)
        #expect(history.first?.vocabId == word.id)
        #expect(history.first?.wordSnapshot == "apple")
    }

    /// 읽기 context가 이전 시점에 묶이지 않는지 — 저장과 조회를 번갈아 되풀이한다
    @Test func historySavedOnMainIsVisibleToNextRead() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let container = try openStore(url: directory.appendingPathComponent("test.sqlite"))
        defer { try? closeStore(container) }
        let context = container.viewContext
        let books = DefaultVocabBookRepository(context: context)
        let book = try books.createBook(title: "my", bookType: .myBook, level: nil)
        let word = try books.addVocab(bookId: book.id, word: "apple", meaning: "사과",
                                      bookType: .myBook, level: nil, partOfSpeech: .noun)
        try books.setActive(id: book.id, isActive: true)
        let histories = DefaultLearningHistoryRepository(context: context)
        let fetchVocabs = DefaultFetchVocabsUseCase(
            vocabBookRepository: books,
            remoteVocabBookRepository: ControlledRemoteVocabBookRepository(),
            learningHistoryRepository: DefaultLearningHistoryRepository(context: context)
        )
        #expect(try histories.fetchLatestHistory() == nil)

        var saved: [LearningHistory] = []
        for hour in [3.0, 2.0, 1.0] {
            let answer = makeQuizAnswer(word, createAt: hoursAgo(hour))
            try histories.addHistory(answer)
            saved.append(answer.history)

            #expect(try await histories.fetchAllHistory() == saved)
            #expect(try await fetchVocabs.executeActive().map(\.learningCount) == [saved.count])
            #expect(try histories.fetchLatestHistory() == answer.history)
            #expect(try await histories.fetchStatsRecords().histories == saved)
        }

        // 늦게 저장한 옛 기록은 마지막 기록이 아니다
        try histories.addHistory(makeQuizAnswer(word, createAt: hoursAgo(5)))
        #expect(try histories.fetchLatestHistory() == saved.last)
    }

    private func openStore(url: URL) throws -> NSPersistentContainer {
        let container = NSPersistentContainer(name: "Model", managedObjectModel: testModel)
        let description = NSPersistentStoreDescription(url: url)
        description.shouldAddStoreAsynchronously = false
        container.persistentStoreDescriptions = [description]
        var loadError: Error?
        container.loadPersistentStores { _, error in loadError = error }
        if let loadError { throw loadError }
        return container
    }

    private func closeStore(_ container: NSPersistentContainer) throws {
        container.viewContext.reset()
        for store in container.persistentStoreCoordinator.persistentStores {
            try container.persistentStoreCoordinator.remove(store)
        }
    }
}
