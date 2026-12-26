import ConcurrencyExtras
@testable import Danogotchi
@testable import Domain
@testable import DomainTesting
import Foundation
import Testing

/// 단어 유스케이스가 실제 저장소에 남기는 결과 확인
@Suite(.tags(.integration))
@MainActor
final class VocabPersistenceTests {
    private let myBookKey = VocabBookKey(topic: .myBook, level: nil)
    private let analytics = MockAnalyticsTracking(trackHandler: { _ in })
    private let books: DefaultVocabBookRepository
    private let words: DefaultVocabRepository
    private let histories: DefaultLearningHistoryRepository

    init() {
        let context = makeInMemoryContext()
        books = DefaultVocabBookRepository(context: context)
        words = DefaultVocabRepository(context: context)
        histories = DefaultLearningHistoryRepository(context: context)
    }

    @Test func activeWordsCarryStoredHistoryAndSavedState() async throws {
        let myBook = try books.createBook(title: "my", bookType: .myBook, level: nil)
        let server = makeServerVocabs(travelA1, words: ["airport", "depart"])
        _ = try books.importBook(key: travelA1, vocabs: server, isActive: true)
        _ = try books.addVocab(server[0].copiedToMyBook(id: UUID(), createAt: testBase), toBookId: myBook.id)
        try histories.addHistory(makeQuizAnswer(server[0]))
        try histories.addHistory(makeQuizAnswer(server[0], isCorrect: false))

        let items = try await DefaultFetchActiveVocabsUseCase(
            vocabBookRepository: books, learningHistoryRepository: histories
        ).execute()

        #expect(Set(items) == [
            LearningVocab(word: server[0], learningCount: 2, accuracy: 0.5, isSaved: true),
            LearningVocab(word: server[1], learningCount: 0, accuracy: 0, isSaved: false)
        ])
    }

    @Test func turningOffDownloadedBookKeepsWordsAndTurningOnSkipsDownload() async throws {
        let server = makeServerVocabs(travelA1, words: ["airport", "depart"])
        let remote = MockRemoteVocabBookRepository(fetchVocabsHandler: { _ in server })
        let useCase = makeSetActive(remote: remote)

        try await useCase.execute(key: travelA1, isActive: true, loaded: [])
        let travel = try #require(try books.readBookSummary(key: travelA1))
        #expect(travel.isActive)
        #expect(try books.fetchVocabs(inBookId: travel.id) == server, "서버 id를 그대로 쓴다")

        try await useCase.execute(key: travelA1, isActive: false, loaded: [])
        #expect(try books.readActiveBooks().isEmpty)
        #expect(try books.fetchVocabs(inBookId: travel.id) == server)

        try await useCase.execute(key: travelA1, isActive: true, loaded: [])
        #expect(try books.readActiveBooks().map(\.id) == [travel.id])
        #expect(remote.fetchVocabsCalls.value == [travelA1])
    }

    @Test func choosingAnotherInterestKeepsOnlyItActiveAndKeepsEarlierWords() async throws {
        let server = [
            travelA1: makeServerVocabs(travelA1, words: ["airport"]),
            lifeA1: makeServerVocabs(lifeA1, words: ["breakfast"])
        ]
        let useCase = DefaultSelectInterestUseCase(
            setActiveBookUseCase: makeSetActive(remote: MockRemoteVocabBookRepository(fetchVocabsHandler: { server[$0] ?? [] })),
            vocabBookRepository: books,
            analytics: analytics
        )

        try await useCase.execute(topic: .travel)
        try await useCase.execute(topic: .life)

        #expect(try books.readActiveBooks().map(\.key) == [lifeA1])
        let travel = try #require(try books.readBookSummary(key: travelA1))
        #expect(try books.fetchVocabs(inBookId: travel.id) == server[travelA1])
    }

    @Test func addedWordIsStoredInMyBookAndCanBeEditedAndDeleted() throws {
        let myBook = try books.createBook(title: "my", bookType: .myBook, level: nil)
        let added = try DefaultAddVocabUseCase(
            vocabBookRepository: books, analytics: analytics, makeID: { UUID() }, now: { testBase }
        ).execute(word: "apple", meaning: "사과", partOfSpeech: .noun)
        #expect(try books.fetchVocabs(inBookId: myBook.id) == [added])

        try DefaultUpdateVocabUseCase(vocabRepository: words)
            .execute(id: added.id, word: "depart", meaning: "출발하다", partOfSpeech: .verb)
        let edited = try #require(try words.readVocab(id: added.id))
        #expect(edited.word == "depart")
        #expect(edited.meaning == "출발하다")
        #expect(edited.partOfSpeech == .verb)

        try DefaultDeleteVocabUseCase(vocabRepository: words).execute(vocab: edited)
        #expect(try books.fetchVocabs(inBookId: myBook.id).isEmpty)
    }

    @Test func savedCopyKeepsSourceAndUnsavingRemovesOnlyTheCopy() throws {
        let myBook = try books.createBook(title: "my", bookType: .myBook, level: nil)
        let airport = makeServerVocabs(travelA1, words: ["airport"])[0]
        let travel = try books.importBook(key: travelA1, vocabs: [airport], isActive: false)
        let useCase = DefaultToggleSaveVocabUseCase(
            vocabBookRepository: books, vocabRepository: words, analytics: analytics,
            makeID: { UUID() }, now: { testBase }
        )

        #expect(try useCase.execute(vocab: airport))
        let copy = try #require(try books.findVocab(inBookId: myBook.id, sourceWordId: airport.id))
        #expect(copy.word == "airport")
        #expect(copy.originalTopic == BookTopic.travel.rawValue)

        #expect(try !useCase.execute(vocab: airport))
        #expect(try books.fetchVocabs(inBookId: myBook.id).isEmpty)
        #expect(try books.fetchVocabs(inBookId: travel.id) == [airport])
    }

    private func makeSetActive(remote: MockRemoteVocabBookRepository) -> DefaultSetActiveBookUseCase {
        DefaultSetActiveBookUseCase(vocabBookRepository: books, remoteVocabBookRepository: remote, analytics: analytics)
    }
}
