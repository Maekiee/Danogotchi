@testable import Danogotchi
import Foundation
import Testing

@MainActor
final class VocabUseCaseTests {
    @Test("executeActive는 학습중 추천단어장에 이력과 저장상태를 합친다") func executeActiveMergesHistoryAndSavedStateIntoActiveRecommendedBooks() async throws {
        let sut = makeSUT()
        let myBook = try sut.books.createBook(title: "나의 단어장", bookType: .myBook, level: nil)
        let travelBook = try sut.books.createBook(title: "여행", bookType: .travel, level: .a1)
        let savedWord = try sut.books.addVocab(
            bookId: travelBook.id,
            word: "airport",
            meaning: "공항",
            bookType: .travel,
            level: .a1,
            partOfSpeech: .noun
        )
        let unsavedWord = try sut.books.addVocab(
            bookId: travelBook.id,
            word: "depart",
            meaning: "출발하다",
            bookType: .travel,
            level: .a1,
            partOfSpeech: .verb
        )
        _ = try sut.books.addVocab(bookId: myBook.id, from: savedWord)
        try sut.histories.addHistory(makeQuizAnswer(savedWord))
        try sut.histories.addHistory(makeQuizAnswer(savedWord, isCorrect: false))
        try sut.books.setActive(id: travelBook.id, isActive: true)

        let items = try await sut.useCase.executeActive()
        let itemsById = Dictionary(uniqueKeysWithValues: items.map { ($0.word.id, $0) })
        let savedItem = try #require(itemsById[savedWord.id])
        let unsavedItem = try #require(itemsById[unsavedWord.id])

        #expect(items.count == 2)
        #expect(savedItem.learningCount == 2)
        #expect(abs(savedItem.accuracy - 0.5) <= 0.001)
        #expect(savedItem.isSaved)
        #expect(unsavedItem.learningCount == 0)
        #expect(!unsavedItem.isSaved)
    }

    @Test("executeActive는 학습중 단어장이 없으면 빈 배열을 반환한다") func executeActiveReturnsEmptyWithoutActiveBooks() async throws {
        #expect(try await makeSUT().useCase.executeActive().isEmpty)
    }

    @Test("executeActive는 학습중 단어장을 합치고 원본이 있는 저장 복사본은 뺀다") func executeActiveMergesActiveBooksAndDropsSavedCopiesWithOriginal(
    ) async throws {
        let sut = makeSUT()
        let myBook = try sut.books.createBook(title: "나의 단어장", bookType: .myBook, level: nil)
        let travel = try sut.books.createBook(title: "여행", bookType: .travel, level: .a1)
        let airport = try sut.books.addVocab(bookId: travel.id, word: "airport", meaning: "공항",
                                             bookType: .travel, level: .a1, partOfSpeech: .noun)
        let copy = try sut.books.addVocab(bookId: myBook.id, from: airport)
        let own = try sut.books.addVocab(bookId: myBook.id, word: "apple", meaning: "사과",
                                         bookType: .myBook, level: nil, partOfSpeech: .noun)
        try sut.books.setActive(id: travel.id, isActive: true)
        try sut.books.setActive(id: myBook.id, isActive: true)

        let items = try await sut.useCase.executeActive()

        #expect(Set(items.map(\.word.id)) == [airport.id, own.id])
        #expect(!items.contains { $0.word.id == copy.id })
        #expect(items.first { $0.word.id == airport.id }?.isSaved == true)
        #expect(items.first { $0.word.id == own.id }?.isSaved == false)

        // 원본 단어장을 끄면 복사본이 나의 단어장 단어로 보인다
        try sut.books.setActive(id: travel.id, isActive: false)
        #expect(try await (Set(sut.useCase.executeActive().map(\.word.id))) == [copy.id, own.id])
    }

    @Test("isActiveBook은 학습중이면 true 받지 않은 단어장이면 nil이다") func isActiveBookIsTrueForActiveAndNilForUndownloaded() throws {
        let sut = makeSUT()
        let travel = try sut.books.createBook(title: "여행", bookType: .travel, level: .a1)
        _ = try sut.books.createBook(title: "감정", bookType: .emotion, level: .a1)
        try sut.books.setActive(id: travel.id, isActive: true)
        let useCase = DefaultIsActiveBookUseCase(vocabBookRepository: sut.books)

        #expect(try useCase.execute(key: travelA1) == true)
        #expect(try useCase.execute(key: VocabBookKey(topic: .emotion, level: .a1)) == false)
        #expect(try useCase.execute(key: lifeA1) == nil)
        #expect(try useCase.execute(key: VocabBookKey(topic: .travel, level: .a2)) == nil)
    }

    @Test("setActive는 단어장마다 독립적으로 켜고 끈다") func setActiveTogglesEachBookIndependently() throws {
        let sut = makeSUT()
        let travel = try sut.books.createBook(title: "여행", bookType: .travel, level: .a1)
        let emotion = try sut.books.createBook(title: "감정", bookType: .emotion, level: .a1)

        try sut.books.setActive(id: travel.id, isActive: true)
        try sut.books.setActive(id: emotion.id, isActive: true)
        #expect(try (sut.books.readActiveBooks().map(\.id)) == [travel.id, emotion.id])

        try sut.books.setActive(id: travel.id, isActive: false)
        #expect(try (sut.books.readActiveBooks().map(\.id)) == [emotion.id])
    }

    @Test("setActiveBook은 받지 않은 단어장을 서버 ID 그대로 저장하고 학습중으로 둔다") func setActiveBookStoresUndownloadedBookWithServerIDAsActive() async throws {
        let sut = makeSUT()
        let serverWords = makeServerVocabs(businessA1, words: ["meeting", "invoice"])
        sut.remote.vocabs[businessA1] = serverWords

        try await sut.setActive.execute(key: businessA1, isActive: true, loaded: [])

        let book = try #require(try sut.books.readBookSummary(key: businessA1))
        let words = try sut.books.fetchVocabs(inBookId: book.id)
        #expect(book.isActive)
        #expect(words.map(\.id) == serverWords.map(\.id))
        #expect(words.map(\.word) == ["meeting", "invoice"])
        #expect(sut.remote.fetchedKeys == [businessA1])
        #expect(sut.analytics.events == [.vocabBookToggled(key: businessA1, isActive: true)])
    }

    @Test("setActiveBook은 화면이 받아 둔 단어가 있으면 서버를 읽지 않고 저장한다") func setActiveBookSavesPrefetchedWordsWithoutReadingServer() async throws {
        let sut = makeSUT()
        let loaded = makeServerVocabs(businessA1, words: ["meeting", "invoice"])

        try await sut.setActive.execute(key: businessA1, isActive: true, loaded: loaded)

        let book = try #require(try sut.books.readBookSummary(key: businessA1))
        #expect(book.isActive)
        #expect(try (sut.books.fetchVocabs(inBookId: book.id).map(\.id)) == loaded.map(\.id))
        #expect(sut.remote.fetchedKeys.isEmpty)
        #expect(sut.analytics.events == [.vocabBookToggled(key: businessA1, isActive: true)])
    }

    @Test("setActiveBook은 받은 단어장을 끄면 끈 상태로 기록한다") func setActiveBookRecordsInactiveWhenTurningOffDownloadedBook() async throws {
        let sut = makeSUT()
        _ = try sut.books.importBook(key: travelA1, vocabs: makeServerVocabs(travelA1, words: ["airport"]), isActive: true)

        try await sut.setActive.execute(key: travelA1, isActive: false, loaded: [])

        #expect(sut.analytics.events == [.vocabBookToggled(key: travelA1, isActive: false)])
    }

    @Test("setActiveBook은 받지 않은 단어장을 끄면 바뀐 게 없어 기록하지 않는다") func setActiveBookRecordsNothingWhenTurningOffUndownloadedBook() async throws {
        let sut = makeSUT()

        try await sut.setActive.execute(key: travelA1, isActive: false, loaded: [])

        #expect(sut.analytics.events.isEmpty)
    }

    @Test("setActiveBook은 서버 단어가 0개면 던지고 아무것도 저장하지 않는다") func setActiveBookThrowsAndSavesNothingWhenServerHasNoWords() async throws {
        let sut = makeSUT()
        sut.remote.vocabs[travelA1] = []

        do {
            try await sut.setActive.execute(key: travelA1, isActive: true, loaded: [])
            Issue.record("빈 단어장은 저장하지 않아야 한다")
        } catch {
            #expect(error as? VocabBookDownloadError == .emptyBook)
        }
        #expect(try sut.books.readBookSummaries().isEmpty)
        #expect(sut.analytics.events.isEmpty)
    }

    @Test("setActiveBook은 이미 받은 단어장을 다시 받지 않는다") func setActiveBookDoesNotRedownloadDownloadedBook() async throws {
        let sut = makeSUT()
        // 서버 ID 이전 설치본 — 같은 주제·레벨이면 받은 단어장이다
        let legacy = try sut.books.createBook(title: "Travel", bookType: .travel, level: .a1)
        sut.remote.vocabs[travelA1] = makeServerVocabs(travelA1, words: ["airport"])

        try await sut.setActive.execute(key: travelA1, isActive: true, loaded: [])

        #expect(try (sut.books.readActiveBooks().map(\.id)) == [legacy.id])
        #expect(try (sut.books.readAllBooks(bookType: .travel).count) == 1)
        #expect(sut.remote.fetchedKeys.isEmpty)
    }

    @Test("setActiveBook 해제는 단어를 남기고 다시 켤때 받지 않는다") func setActiveBookOffKeepsWordsAndSkipsDownloadWhenTurnedBackOn() async throws {
        let sut = makeSUT()
        let serverWords = makeServerVocabs(travelA1, words: ["airport", "depart"])
        sut.remote.vocabs[travelA1] = serverWords
        try await sut.setActive.execute(key: travelA1, isActive: true, loaded: [])

        try await sut.setActive.execute(key: travelA1, isActive: false, loaded: [])
        #expect(try sut.books.readActiveBooks().isEmpty)
        let travel = try #require(try sut.books.readBookSummary(key: travelA1))
        #expect(try (sut.books.fetchVocabs(inBookId: travel.id).map(\.id)) == serverWords.map(\.id))

        try await sut.setActive.execute(key: travelA1, isActive: true, loaded: [])
        #expect(try (sut.books.readActiveBooks().map(\.key)) == [travelA1])
        #expect(sut.remote.fetchedKeys == [travelA1])
    }

    @Test("setActiveBook 해제는 받지 않은 단어장이면 아무것도 하지 않는다") func setActiveBookOffDoesNothingForUndownloadedBook() async throws {
        let sut = makeSUT()

        try await sut.setActive.execute(key: travelA1, isActive: false, loaded: [])

        #expect(try sut.books.readAllBooks().isEmpty)
        #expect(sut.remote.fetchedKeys.isEmpty)
    }

    @Test("setActiveBook은 받는 사이 저장된 단어장을 중복 저장하지 않는다") func setActiveBookDoesNotDuplicateBookSavedDuringDownload() async throws {
        let sut = makeSUT()
        sut.remote.vocabs[travelA1] = makeServerVocabs(travelA1, words: ["airport"])
        sut.remote.beforeVocabsResponse = { [books = sut.books] in
            _ = try books.importBook(key: travelA1, vocabs: [], isActive: false)
        }

        try await sut.setActive.execute(key: travelA1, isActive: true, loaded: [])

        let travelBooks = try sut.books.readAllBooks(bookType: .travel)
        #expect(travelBooks.count == 1)
        #expect(travelBooks.first?.isActive == true)
    }

    @Test("setActiveBook은 받기에 실패하면 던지고 아무것도 저장하지 않는다") func setActiveBookThrowsAndSavesNothingWhenDownloadFails() async throws {
        let sut = makeSUT()
        sut.remote.vocabsError = URLError(.notConnectedToInternet)

        do {
            try await sut.setActive.execute(key: travelA1, isActive: true, loaded: [])
            Issue.record("받기 실패를 전달해야 한다")
        } catch {
            #expect((error as? URLError)?.code == .notConnectedToInternet)
        }
        #expect(try sut.books.readAllBooks().isEmpty)
    }

    @Test("fetchVocabs는 받은 단어장은 로컬에서 받지 않은 단어장은 서버에서 읽는다") func fetchVocabsReadsDownloadedBooksLocallyAndOthersFromServer() async throws {
        let sut = makeSUT()
        let myBook = try sut.books.createBook(title: "나의 단어장", bookType: .myBook, level: nil)
        let travel = try sut.books.createBook(title: "여행", bookType: .travel, level: .a1)
        let airport = try sut.books.addVocab(bookId: travel.id, word: "airport", meaning: "공항",
                                             bookType: .travel, level: .a1, partOfSpeech: .noun)
        let serverWords = makeServerVocabs(businessA1, words: ["meeting", "invoice"])
        sut.remote.vocabs[businessA1] = serverWords
        // 받기 전에 저장한 서버 단어도 서버 ID로 저장 여부가 이어진다
        _ = try sut.books.addVocab(bookId: myBook.id, from: serverWords[1])

        let local = try await sut.useCase.execute(key: travelA1, loaded: [])
        #expect(local.map(\.word.id) == [airport.id])
        #expect(sut.remote.fetchedKeys.isEmpty)

        let remote = try await sut.useCase.execute(key: businessA1, loaded: [])
        #expect(remote.map(\.word.id) == serverWords.map(\.id))
        #expect(remote.map(\.isSaved) == [false, true])
        #expect(sut.remote.fetchedKeys == [businessA1])
    }

    @Test("addVocab은 나의 단어장에 저장하고 품사를 기록한다") func addVocabSavesToMyBookAndRecordsPartOfSpeech() throws {
        let sut = makeSUT()
        _ = try sut.books.createBook(title: "나의 단어장", bookType: .myBook, level: nil)
        let useCase = DefaultAddVocabUseCase(vocabBookRepository: sut.books, analytics: sut.analytics)

        _ = try useCase.execute(word: "apple", meaning: "사과", partOfSpeech: .noun)

        #expect(sut.analytics.events == [.vocabAdded(partOfSpeech: .noun)])
    }

    @Test("addVocab은 나의 단어장이 없으면 기록하지 않는다") func addVocabRecordsNothingWithoutMyBook() {
        let sut = makeSUT()
        let useCase = DefaultAddVocabUseCase(vocabBookRepository: sut.books, analytics: sut.analytics)

        #expect(throws: Error.self) { try useCase.execute(word: "apple", meaning: "사과", partOfSpeech: .noun) }
        #expect(sut.analytics.events.isEmpty)
    }

    @Test("toggleSaveVocab은 저장과 해제를 번갈아 한다") func toggleSaveVocabAlternatesSaveAndUnsave() throws {
        let sut = makeSUT()
        let myBook = try sut.books.createBook(title: "나의 단어장", bookType: .myBook, level: nil)
        let word = try addTravelWord(to: sut.books)
        let useCase = DefaultToggleSaveVocabUseCase(vocabBookRepository: sut.books, vocabRepository: sut.words, analytics: sut.analytics)

        #expect(try useCase.execute(vocab: word))
        #expect(try (sut.books.findVocab(inBookId: myBook.id, sourceWordId: word.id)?.word) == word.word)

        #expect(try !(useCase.execute(vocab: word)))
        #expect(try (sut.books.findVocab(inBookId: myBook.id, sourceWordId: word.id)) == nil)
        #expect(sut.analytics.events == [
            .recommendedVocabToggled(isSaved: true),
            .recommendedVocabToggled(isSaved: false)
        ])
    }

    @Test("toggleSaveVocab은 나의 단어장이 없으면 entityNotFound를 던진다") func toggleSaveVocabThrowsEntityNotFoundWithoutMyBook() throws {
        let sut = makeSUT()
        let word = try addTravelWord(to: sut.books)
        let useCase = DefaultToggleSaveVocabUseCase(vocabBookRepository: sut.books, vocabRepository: sut.words, analytics: sut.analytics)

        if let error = #expect(throws: (any Error).self, performing: { try useCase.execute(vocab: word) }) {
            #expect(error as? PersistenceError == .entityNotFound)
        }
        #expect(sut.analytics.events.isEmpty)
    }

    @Test("fetchVocabBooks는 나의 단어장 서버 순서 서버에 없는 받은 단어장 순으로 합친다") func fetchVocabBooksOrdersMyBookThenServerOrderThenReceivedOnly() throws {
        let sut = makeSUT()
        let emotion = try sut.books.createBook(title: "감정", bookType: .emotion, level: .a1)
        let travel = try sut.books.createBook(title: "여행", bookType: .travel, level: .a1)
        _ = try sut.books.createBook(title: "나의 단어장", bookType: .myBook, level: nil)
        try sut.books.setActive(id: emotion.id, isActive: true)
        try sut.books.setActive(id: travel.id, isActive: true)
        let remoteBooks = [
            RemoteVocabBook(key: businessA1, wordCount: 2, order: 1),
            RemoteVocabBook(key: travelA1, wordCount: 2, order: 0),
            RemoteVocabBook(key: travelA1, wordCount: 2, order: 2)
        ]

        let cards = try DefaultFetchVocabBooksUseCase(vocabBookRepository: sut.books, remoteVocabBookRepository: sut.remote)
            .execute(remoteBooks: remoteBooks)

        let emotionA1 = VocabBookKey(topic: .emotion, level: .a1)
        #expect(cards.map(\.key) == [VocabBookKey(topic: .myBook, level: nil), travelA1, businessA1, emotionA1])
        #expect(cards.filter(\.isActive).map(\.key) == [travelA1, emotionA1])
    }

    @Test("fetchRemoteBooks는 실패를 던진다") func fetchRemoteBooksThrowsFailure() async throws {
        let sut = makeSUT()
        sut.remote.books = .failure(URLError(.notConnectedToInternet))
        let useCase = DefaultFetchVocabBooksUseCase(vocabBookRepository: sut.books, remoteVocabBookRepository: sut.remote)

        do {
            _ = try await useCase.fetchRemoteBooks()
            Issue.record("실패를 숨기지 않아야 화면이 다시 받을 수 있다")
        } catch {
            #expect((error as? URLError)?.code == .notConnectedToInternet)
        }
    }

    @Test("activeBookChanged는 학습중 단어장 변경을 전달한다") func activeBookChangedDeliversActiveBookChanges() async throws {
        let sut = makeSUT()
        let book = try sut.books.createBook(title: "여행", bookType: .travel, level: .a1)
        // 변경 전에 구독을 등록한다
        var changes = sut.useCase.activeBookChanged.makeAsyncIterator()

        try sut.books.setActive(id: book.id, isActive: true)

        let received: Void? = await changes.next()
        #expect(received != nil)
    }

    private struct SUT {
        let useCase: DefaultFetchVocabsUseCase
        let setActive: DefaultSetActiveBookUseCase
        let books: DefaultVocabBookRepository
        let remote: ControlledRemoteVocabBookRepository
        let histories: DefaultLearningHistoryRepository
        let words: DefaultVocabRepository
        let analytics: SpyAnalyticsTracker
    }

    private func makeSUT() -> SUT {
        let context = makeInMemoryContext()
        let books = DefaultVocabBookRepository(context: context)
        let remote = ControlledRemoteVocabBookRepository()
        let histories = DefaultLearningHistoryRepository(context: context)
        let analytics = SpyAnalyticsTracker()
        return SUT(
            useCase: DefaultFetchVocabsUseCase(
                vocabBookRepository: books,
                remoteVocabBookRepository: remote,
                learningHistoryRepository: histories
            ),
            setActive: DefaultSetActiveBookUseCase(vocabBookRepository: books, remoteVocabBookRepository: remote, analytics: analytics),
            books: books,
            remote: remote,
            histories: histories,
            words: DefaultVocabRepository(context: context),
            analytics: analytics
        )
    }

    private func addTravelWord(to books: DefaultVocabBookRepository) throws -> Vocab {
        let travel = try books.createBook(title: "여행", bookType: .travel, level: .a1)
        return try books.addVocab(bookId: travel.id, word: "airport", meaning: "공항",
                                  bookType: .travel, level: .a1, partOfSpeech: .noun)
    }
}
