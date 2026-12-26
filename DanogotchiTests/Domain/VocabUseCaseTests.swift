import ConcurrencyExtras
@testable import Domain
@testable import DomainTesting
import Foundation
import Testing

@MainActor
final class VocabUseCaseTests {
    private let myBookKey = VocabBookKey(topic: .myBook, level: nil)
    private let analytics = MockAnalyticsTracking(trackHandler: { _ in })
    private let activeChanges = LockIsolated<[UUID: Bool]>([:])
    private let imports = LockIsolated<[(key: VocabBookKey, vocabs: [Vocab], isActive: Bool)]>([])

    // MARK: - 단어 조회

    @Test("학습중 단어에 이력과 저장 여부를 합친다") func fetchActiveMergesHistoryAndSavedState() async throws {
        let words = makeServerVocabs(travelA1, words: ["airport", "depart"])
        let useCase = makeFetchActive(
            books: [makeBook(travelA1, vocabs: words)],
            myWords: [words[0].copiedToMyBook(id: UUID(), createAt: testBase)],
            stats: [words[0].id: LearningStats(correct: 1, total: 2)]
        )

        #expect(try await useCase.execute() == [
            LearningVocab(word: words[0], learningCount: 2, accuracy: 0.5, isSaved: true),
            LearningVocab(word: words[1], learningCount: 0, accuracy: 0, isSaved: false)
        ])
    }

    @Test("학습중 단어장이 없으면 빈 배열을 반환한다") func fetchActiveReturnsEmptyWithoutActiveBooks() async throws {
        #expect(try await makeFetchActive(books: []).execute().isEmpty)
    }

    @Test("학습중 단어장을 합치고 원본이 있는 저장 복사본은 뺀다") func fetchActiveDropsSavedCopiesWithOriginal() async throws {
        let airport = makeServerVocabs(travelA1, words: ["airport"])[0]
        let copy = airport.copiedToMyBook(id: UUID(), createAt: testBase)
        let own = Vocab.mock()
        let myBook = makeBook(myBookKey, vocabs: [copy, own])

        let items = try await makeFetchActive(
            books: [makeBook(travelA1, vocabs: [airport]), myBook], myWords: [copy, own]
        ).execute()
        #expect(items.map(\.word) == [airport, own])
        #expect(items.map(\.isSaved) == [true, false])

        let onlyMyBook = try await makeFetchActive(books: [myBook], myWords: [copy, own]).execute()
        #expect(onlyMyBook.map(\.word) == [copy, own])
    }

    @Test("받은 단어장은 로컬에서, 받지 않은 단어장은 받아 둔 단어나 서버에서 읽는다") func fetchBookVocabsReadsLocalThenLoadedThenServer(
    ) async throws {
        let local = makeServerVocabs(travelA1, words: ["airport", "depart"])
        let server = makeServerVocabs(businessA1, words: ["meeting", "invoice"])
        let myWords = [Vocab.mock(), server[1].copiedToMyBook(id: UUID(), createAt: testBase)]
        let travel = VocabBookSummary(id: UUID(), key: travelA1, isActive: false)
        let myBook = VocabBookSummary(id: UUID(), key: myBookKey, isActive: false)
        let remote = MockRemoteVocabBookRepository(fetchVocabsHandler: { _ in server })
        let useCase = DefaultFetchBookVocabsUseCase(
            vocabBookRepository: MockVocabBookRepository(
                readBookSummariesHandler: { [myBook, travel] },
                fetchVocabsHandler: { $0 == myBook.id ? myWords : local }
            ),
            remoteVocabBookRepository: remote,
            learningHistoryRepository: MockLearningHistoryRepository(fetchStatsByVocabHandler: { [:] })
        )

        #expect(try await useCase.execute(key: travelA1, loaded: []).map(\.word) == local)
        #expect(try await useCase.execute(key: myBookKey, loaded: []).map(\.word) == myWords.reversed())
        #expect(try await useCase.execute(key: businessA1, loaded: server).map(\.word) == server)
        #expect(remote.fetchVocabsCalls.value.isEmpty)

        let downloaded = try await useCase.execute(key: businessA1, loaded: [])
        #expect(downloaded.map(\.word) == server)
        #expect(downloaded.map(\.isSaved) == [false, true])
        #expect(remote.fetchVocabsCalls.value == [businessA1])
    }

    // MARK: - 단어장 목록

    @Test("나의 단어장, 서버 순서, 서버에 없는 받은 단어장 순으로 합친다") func fetchVocabBooksOrdersMyBookThenServerOrderThenReceivedOnly() throws {
        let emotionA1 = VocabBookKey(topic: .emotion, level: .a1)
        let useCase = DefaultFetchVocabBooksUseCase(vocabBookRepository: MockVocabBookRepository(
            readBookSummariesHandler: { [myBookKey] in
                [
                    VocabBookSummary(id: UUID(), key: emotionA1, isActive: true),
                    VocabBookSummary(id: UUID(), key: travelA1, isActive: true),
                    VocabBookSummary(id: UUID(), key: myBookKey, isActive: false)
                ]
            }
        ))

        let books = try useCase.execute(remoteBooks: [
            RemoteVocabBook(key: businessA1, wordCount: 2, order: 1),
            RemoteVocabBook(key: travelA1, wordCount: 2, order: 0),
            RemoteVocabBook(key: travelA1, wordCount: 2, order: 2)
        ])

        #expect(books == [
            VocabBookStatus(key: myBookKey, isActive: false),
            VocabBookStatus(key: travelA1, isActive: true),
            VocabBookStatus(key: businessA1, isActive: false),
            VocabBookStatus(key: emotionA1, isActive: true)
        ])
    }

    @Test("서버 목록 읽기 실패를 던진다") func fetchRemoteBooksThrowsFailure() async {
        let useCase = DefaultFetchRemoteVocabBooksUseCase(remoteVocabBookRepository: MockRemoteVocabBookRepository(
            fetchBooksHandler: { throw URLError(.notConnectedToInternet) }
        ))
        await #expect(throws: URLError(.notConnectedToInternet), "실패를 숨기지 않아야 화면이 다시 받을 수 있다") {
            try await useCase.execute()
        }
    }

    // MARK: - 학습중 변경

    @Test("isActiveBook은 받지 않은 단어장이면 nil이다") func isActiveBookIsNilForUndownloaded() throws {
        let useCase = DefaultIsActiveBookUseCase(vocabBookRepository: MockVocabBookRepository(
            readBookSummariesHandler: {
                [
                    VocabBookSummary(id: UUID(), key: travelA1, isActive: true),
                    VocabBookSummary(id: UUID(), key: businessA1, isActive: false)
                ]
            }
        ))

        #expect(try useCase.execute(key: travelA1) == true)
        #expect(try useCase.execute(key: businessA1) == false)
        #expect(try useCase.execute(key: lifeA1) == nil)
        #expect(try useCase.execute(key: VocabBookKey(topic: .travel, level: .a2)) == nil)
    }

    @Test("받지 않은 단어장을 켜면 서버 단어를 저장하고 학습중으로 둔다") func setActiveBookImportsServerWordsAsActive() async throws {
        let server = makeServerVocabs(businessA1, words: ["meeting", "invoice"])
        let remote = MockRemoteVocabBookRepository(fetchVocabsHandler: { _ in server })

        try await makeSetActive(remote: remote).execute(key: businessA1, isActive: true, loaded: [])

        #expect(remote.fetchVocabsCalls.value == [businessA1])
        #expect(imports.value.map(\.key) == [businessA1])
        #expect(imports.value.first?.vocabs == server)
        #expect(imports.value.first?.isActive == true)
        #expect(analytics.trackCalls.value == [.vocabBookToggled(key: businessA1, isActive: true)])
    }

    @Test("화면이 받아 둔 단어가 있으면 서버를 읽지 않고 저장한다") func setActiveBookSavesLoadedWordsWithoutReadingServer() async throws {
        let loaded = makeServerVocabs(businessA1, words: ["meeting", "invoice"])

        try await makeSetActive().execute(key: businessA1, isActive: true, loaded: loaded)

        #expect(imports.value.first?.vocabs == loaded)
        #expect(analytics.trackCalls.value == [.vocabBookToggled(key: businessA1, isActive: true)])
    }

    @Test("받은 단어장은 다시 받지 않고 학습중 여부만 바꾼다", arguments: [true, false])
    func setActiveBookOnlyTogglesDownloadedBook(isActive: Bool) async throws {
        let travel = VocabBookSummary(id: UUID(), key: travelA1, isActive: !isActive)

        try await makeSetActive(books: LockIsolated([travel])).execute(key: travelA1, isActive: isActive, loaded: [])

        #expect(activeChanges.value == [travel.id: isActive])
        #expect(imports.value.isEmpty)
        #expect(analytics.trackCalls.value == [.vocabBookToggled(key: travelA1, isActive: isActive)])
    }

    @Test("받지 않은 단어장을 끄면 아무것도 하지 않는다") func setActiveBookOffDoesNothingForUndownloadedBook() async throws {
        try await makeSetActive().execute(key: travelA1, isActive: false, loaded: [])

        #expect(imports.value.isEmpty)
        #expect(analytics.trackCalls.value.isEmpty)
    }

    @Test("서버 단어가 0개면 던지고 저장하지 않는다") func setActiveBookThrowsAndSavesNothingWhenServerHasNoWords() async {
        let useCase = makeSetActive(remote: MockRemoteVocabBookRepository(fetchVocabsHandler: { _ in [] }))

        await #expect(throws: VocabBookDownloadError.emptyBook) {
            try await useCase.execute(key: travelA1, isActive: true, loaded: [])
        }
        #expect(imports.value.isEmpty)
        #expect(analytics.trackCalls.value.isEmpty)
    }

    @Test("받기에 실패하면 던지고 저장하지 않는다") func setActiveBookThrowsAndSavesNothingWhenDownloadFails() async {
        let useCase = makeSetActive(remote: MockRemoteVocabBookRepository(
            fetchVocabsHandler: { _ in throw URLError(.notConnectedToInternet) }
        ))

        await #expect(throws: URLError(.notConnectedToInternet)) {
            try await useCase.execute(key: travelA1, isActive: true, loaded: [])
        }
        #expect(imports.value.isEmpty)
        #expect(analytics.trackCalls.value.isEmpty)
    }

    @Test("받는 사이 저장된 단어장을 중복 저장하지 않는다") func setActiveBookDoesNotDuplicateBookSavedDuringDownload() async throws {
        let travel = VocabBookSummary(id: UUID(), key: travelA1, isActive: false)
        let books = LockIsolated<[VocabBookSummary]>([])
        let server = makeServerVocabs(travelA1, words: ["airport"])
        let remote = MockRemoteVocabBookRepository(fetchVocabsHandler: { _ in
            books.setValue([travel])
            return server
        })

        try await makeSetActive(books: books, remote: remote).execute(key: travelA1, isActive: true, loaded: [])

        #expect(imports.value.isEmpty)
        #expect(activeChanges.value == [travel.id: true])
        #expect(analytics.trackCalls.value == [.vocabBookToggled(key: travelA1, isActive: true)])
    }

    // MARK: - 단어 추가·저장

    @Test("직접 입력한 단어를 나의 단어장에 저장하고 품사를 기록한다") func addVocabSavesToMyBookAndRecordsPartOfSpeech() throws {
        let myBook = VocabBookSummary(id: UUID(), key: myBookKey, isActive: false)
        let id = UUID()
        let added = LockIsolated<[UUID: Vocab]>([:])
        let useCase = DefaultAddVocabUseCase(
            vocabBookRepository: MockVocabBookRepository(
                readBookSummariesHandler: { [myBook] },
                addVocabHandler: { vocab, bookID in
                    added.withValue { $0[bookID] = vocab }
                    return vocab
                }
            ),
            analytics: analytics, makeID: { id }, now: { testBase }
        )

        let vocab = try useCase.execute(word: "apple", meaning: "사과", partOfSpeech: .noun)

        #expect(vocab == .userAdded(id: id, word: "apple", meaning: "사과", partOfSpeech: .noun, createAt: testBase))
        #expect(added.value == [myBook.id: vocab])
        #expect(analytics.trackCalls.value == [.vocabAdded(partOfSpeech: .noun)])
    }

    @Test("저장과 해제를 번갈아 한다") func toggleSaveVocabAlternatesSaveAndUnsave() throws {
        let myBook = VocabBookSummary(id: UUID(), key: myBookKey, isActive: false)
        let word = makeServerVocabs(travelA1, words: ["airport"])[0]
        let copyID = UUID()
        let saved = LockIsolated<Vocab?>(nil)
        let vocabs = MockVocabRepository(deleteVocabHandler: { _ in saved.setValue(nil) })
        let useCase = DefaultToggleSaveVocabUseCase(
            vocabBookRepository: MockVocabBookRepository(
                readBookSummariesHandler: { [myBook] },
                addVocabHandler: { vocab, _ in
                    saved.setValue(vocab)
                    return vocab
                },
                findVocabHandler: { _, _ in saved.value }
            ),
            vocabRepository: vocabs, analytics: analytics, makeID: { copyID }, now: { testBase }
        )

        #expect(try useCase.execute(vocab: word))
        #expect(saved.value == word.copiedToMyBook(id: copyID, createAt: testBase))

        #expect(try !useCase.execute(vocab: word))
        #expect(vocabs.deleteVocabCalls.value == [copyID])
        #expect(analytics.trackCalls.value == [
            .recommendedVocabToggled(isSaved: true),
            .recommendedVocabToggled(isSaved: false)
        ])
    }

    @Test("나의 단어장이 없으면 추가도 저장도 entityNotFound를 던지고 기록하지 않는다") func missingMyBookThrowsEntityNotFound() {
        let books = MockVocabBookRepository(readBookSummariesHandler: { [] })
        let add = DefaultAddVocabUseCase(
            vocabBookRepository: books, analytics: analytics, makeID: { UUID() }, now: { testBase }
        )
        let toggle = DefaultToggleSaveVocabUseCase(
            vocabBookRepository: books, vocabRepository: MockVocabRepository(),
            analytics: analytics, makeID: { UUID() }, now: { testBase }
        )

        #expect(throws: PersistenceError.entityNotFound) {
            try add.execute(word: "apple", meaning: "사과", partOfSpeech: .noun)
        }
        #expect(throws: PersistenceError.entityNotFound) { try toggle.execute(vocab: .mock(bookType: .travel)) }
        #expect(analytics.trackCalls.value.isEmpty)
    }

    private func makeBook(_ key: VocabBookKey, vocabs: [Vocab] = []) -> VocabBook {
        VocabBook(
            id: UUID(), title: key.topic.title, bookType: key.topic, level: key.level,
            vocabList: vocabs, isActive: true, createAt: testBase
        )
    }

    /// `myWords`는 나의 단어장에 저장된 단어
    private func makeFetchActive(
        books: [VocabBook], myWords: [Vocab] = [], stats: [UUID: LearningStats] = [:]
    ) -> DefaultFetchActiveVocabsUseCase {
        DefaultFetchActiveVocabsUseCase(
            vocabBookRepository: MockVocabBookRepository(
                readActiveBooksHandler: { books },
                readBookSummariesHandler: { [myBookKey] in [VocabBookSummary(id: UUID(), key: myBookKey, isActive: false)] },
                fetchVocabsHandler: { _ in myWords }
            ),
            learningHistoryRepository: MockLearningHistoryRepository(fetchStatsByVocabHandler: { stats })
        )
    }

    /// `books`는 받은 단어장, 바꾼 내용은 `activeChanges`와 `imports`에 남음
    private func makeSetActive(
        books: LockIsolated<[VocabBookSummary]> = LockIsolated([]),
        remote: MockRemoteVocabBookRepository = MockRemoteVocabBookRepository()
    ) -> DefaultSetActiveBookUseCase {
        let imported = makeBook(travelA1)
        return DefaultSetActiveBookUseCase(
            vocabBookRepository: MockVocabBookRepository(
                setActiveHandler: { [activeChanges] id, isActive in activeChanges.withValue { $0[id] = isActive } },
                importBookHandler: { [imports] key, vocabs, isActive in
                    imports.withValue { $0.append((key, vocabs, isActive)) }
                    return imported
                },
                readBookSummariesHandler: { books.value }
            ),
            remoteVocabBookRepository: remote,
            analytics: analytics
        )
    }
}
