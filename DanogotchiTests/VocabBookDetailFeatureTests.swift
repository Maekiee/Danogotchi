import ComposableArchitecture
import CoreData
@testable import Danogotchi
import Testing

@MainActor
final class VocabBookDetailFeatureTests {
    private let activeChangeFailure = AlertState<Never>.notice(
        TextState("단어장 상태를 변경하거나 불러오지 못했어요. 다시 시도해주세요.")
    )

    @Test func appearLoadsBookWordsAndActiveState() async throws {
        let fixture = try Fixture(key: travelA1)
        await fixture.appear()
        #expect(fixture.state.words.map(\.word.word) == ["airport", "depart"])
        #expect(fixture.state.words.map(\.isSaved) == [false, false])
        #expect(fixture.state.isActive == false)

        try fixture.books.setActive(id: fixture.travel.id, isActive: true)
        await fixture.appear()
        #expect(fixture.state.isActive)
        #expect(fixture.state.alert == nil)
        #expect(fixture.remote.fetchedKeys.isEmpty)
    }

    @Test func startLearningActivatesBookInPlace() async throws {
        let fixture = try Fixture(key: travelA1)
        // 화면 진입의 두 응답과 학습중 켜기가 겹쳐 순서가 정해져 있지 않으므로 끝 상태만 확인한다
        fixture.store.exhaustivity = .off
        await fixture.store.send(.appeared)
        await fixture.store.send(.startLearningTapped)
        #expect(fixture.state.isChangingActive || fixture.state.isActive)
        await fixture.store.waitUntil { !$0.isChangingActive }

        #expect(fixture.state.isActive)
        #expect(try (fixture.books.readActiveBooks().map(\.id)) == [fixture.travel.id])
        #expect(fixture.state.alert == nil)
    }

    @Test func tappingLearningAgainTurnsOffAndKeepsWords() async throws {
        let fixture = try Fixture(key: travelA1)
        try fixture.books.setActive(id: fixture.myBook.id, isActive: true)
        try fixture.books.setActive(id: fixture.travel.id, isActive: true)
        await fixture.appear()
        #expect(fixture.state.isActive)

        await fixture.store.send(.startLearningTapped) {
            $0.isChangingActive = true
        }
        await fixture.store.receive(\.setActiveResponse.success) {
            $0.isChangingActive = false
            $0.isActive = false
        }
        // 다른 학습중 단어장은 그대로, 끈 단어장의 단어는 남는다
        #expect(try (fixture.books.readActiveBooks().map(\.id)) == [fixture.myBook.id])
        #expect(try (fixture.books.fetchVocabs(inBookId: fixture.travel.id).count) == 2)
        #expect(fixture.state.alert == nil)
    }

    @Test func startLearningFailureAlertsAndKeepsInactive() async throws {
        let fixture = try Fixture(key: travelA1)
        await fixture.appear()
        fixture.context.failsSave = true
        await fixture.store.send(.startLearningTapped) {
            $0.isChangingActive = true
        }
        await fixture.store.receive(\.setActiveResponse.failure) {
            $0.isChangingActive = false
            $0.alert = self.activeChangeFailure
        }

        #expect(fixture.state.isActive == false)
        #expect(try fixture.books.readActiveBooks().isEmpty)
    }

    @Test func notDownloadedBookReadsServerOnceThroughReappearAndStartLearning() async throws {
        let fixture = try Fixture(key: businessA1)
        let serverWords = makeServerVocabs(businessA1, words: ["meeting", "invoice"])
        fixture.remote.vocabs[businessA1] = serverWords
        await fixture.appear()
        #expect(fixture.state.isLoadingWords == false)
        #expect(fixture.state.words.map(\.word.id) == serverWords.map(\.id))
        #expect(fixture.state.isActive == false)
        #expect(try (fixture.books.readBookSummary(key: businessA1)) == nil)

        // 다시 나타나도 받아 둔 단어를 쓴다
        await fixture.appear()
        #expect(fixture.state.words.map(\.word.id) == serverWords.map(\.id))

        await fixture.store.send(.startLearningTapped) {
            $0.isChangingActive = true
        }
        await fixture.store.receive(\.setActiveResponse.success) {
            $0.isChangingActive = false
            $0.isActive = true
        }
        let book = try #require(try fixture.books.readBookSummary(key: businessA1))
        #expect(try (fixture.books.fetchVocabs(inBookId: book.id).map(\.id)) == serverWords.map(\.id))
        #expect(fixture.remote.fetchedKeys == [businessA1])
        #expect(fixture.state.alert == nil)
    }

    @Test func startLearningWhileWordsLoadReadsServerOnce() async throws {
        let fixture = try Fixture(key: businessA1)
        let serverWords = makeServerVocabs(businessA1, words: ["meeting", "invoice"])
        fixture.remote.vocabs[businessA1] = serverWords

        // 화면 진입의 두 응답과 학습중 켜기가 겹쳐 순서가 정해져 있지 않으므로 끝 상태만 확인한다
        fixture.store.exhaustivity = .off
        await fixture.store.send(.appeared)
        await fixture.store.send(.startLearningTapped)
        await fixture.store.waitUntil { !$0.isChangingActive && !$0.isLoadingWords }

        #expect(fixture.state.isActive)
        let book = try #require(try fixture.books.readBookSummary(key: businessA1))
        #expect(try (fixture.books.fetchVocabs(inBookId: book.id).map(\.id)) == serverWords.map(\.id))
        #expect(fixture.remote.fetchedKeys == [businessA1], "읽은 단어를 넘겨 서버를 다시 읽지 않는다")
    }

    @Test func startLearningTappedBeforeWordsArriveWaitsForThem() async throws {
        let serverWords = makeServerVocabs(businessA1, words: ["meeting", "invoice"])
        // 단어 읽기가 끝나기 전에 누른 상태
        let fixture = try Fixture(key: businessA1, state: VocabBookDetailFeature.State(key: businessA1, isLoadingWords: true))
        await fixture.store.send(.startLearningTapped) {
            $0.isChangingActive = true
            $0.pendingActive = true
        }
        #expect(fixture.remote.fetchedKeys.isEmpty)

        let words = serverWords.map { VocabDisplayInfo(word: $0, stats: nil) }
        await fixture.store.send(.wordsResponse(.success(words))) {
            $0.isLoadingWords = false
            $0.words = words
            $0.pendingActive = nil
        }
        await fixture.store.receive(\.setActiveResponse.success) {
            $0.isChangingActive = false
            $0.isActive = true
        }
        let book = try #require(try fixture.books.readBookSummary(key: businessA1))
        #expect(try (fixture.books.fetchVocabs(inBookId: book.id).map(\.id)) == serverWords.map(\.id))
        #expect(fixture.remote.fetchedKeys.isEmpty, "읽어 둔 단어를 넘겨 서버를 다시 읽지 않는다")
    }

    /// 단어 읽기가 끝나지 않아도 저장해야 바로 뒤로 가도 잃지 않는다
    @Test(arguments: [true, false])
    func startLearningOnDownloadedBookDoesNotWaitForWords(tapsFirst: Bool) async throws {
        let fixture = try Fixture(key: travelA1, state: VocabBookDetailFeature.State(key: travelA1, isLoadingWords: true))
        if tapsFirst {
            await fixture.store.send(.startLearningTapped) {
                $0.isChangingActive = true
                $0.pendingActive = true
            }
        }
        await fixture.store.send(.activeResponse(.success(false))) {
            $0.isDownloaded = true
            $0.pendingActive = nil
        }
        if !tapsFirst {
            await fixture.store.send(.startLearningTapped) {
                $0.isChangingActive = true
            }
        }
        await fixture.store.receive(\.setActiveResponse.success) {
            $0.isChangingActive = false
            $0.isActive = true
        }

        #expect(fixture.state.isLoadingWords)
        #expect(try (fixture.books.readActiveBooks().map(\.id)) == [fixture.travel.id])
    }

    @Test func moreMenuDoesNotOpenWithOldWordWhileReloading() async throws {
        let key = VocabBookKey(topic: .myBook, level: nil)
        let fixture = try Fixture(key: key, state: VocabBookDetailFeature.State(key: key, isLoadingWords: true))
        await fixture.store.send(.moreTapped(makeQuizWords(1)[0]))
        #expect(fixture.state.menu == nil)
    }

    @Test func serverReadFailureAlerts() async throws {
        let fixture = try Fixture(key: businessA1)
        fixture.remote.vocabsError = URLError(.notConnectedToInternet)
        await fixture.appear()

        #expect(fixture.state.words.isEmpty)
        #expect(fixture.state.alert == .notice(TextState("단어를 불러오지 못했어요. 다시 시도해주세요.")))
        #expect(fixture.reportCount.value == 1, "단어 읽기 실패는 한 번 보고한다 — 오프라인 거르기는 CrashReportPolicy 몫")
    }

    @Test func saveToggleUpdatesOnlyThatWordAndPersists() async throws {
        let fixture = try Fixture(key: travelA1)
        await fixture.appear()
        let airport = fixture.state.words[0].word

        await fixture.store.send(.saveTapped(airport))
        await fixture.store.receive(\.saveResponse) {
            $0.words[0].isSaved = true
        }
        #expect(try (fixture.books.findVocab(inBookId: fixture.myBook.id, sourceWordId: airport.id)) != nil)

        await fixture.store.send(.saveTapped(airport))
        await fixture.store.receive(\.saveResponse) {
            $0.words[0].isSaved = false
        }
        #expect(try (fixture.books.findVocab(inBookId: fixture.myBook.id, sourceWordId: airport.id)) == nil)
        #expect(fixture.state.alert == nil)
    }

    @Test func saveFailureAlertsAndLeavesListUnchanged() async throws {
        let fixture = try Fixture(key: travelA1)
        await fixture.appear()
        fixture.context.failsSave = true
        await fixture.store.send(.saveTapped(fixture.state.words[0].word))
        await fixture.store.receive(\.saveResponse) {
            $0.alert = .notice(TextState("저장하지 못했어요. 다시 시도해주세요."))
        }

        #expect(fixture.state.words.map(\.isSaved) == [false, false])
        #expect(fixture.reportCount.value == 0, "저장 실패는 saveOrRollback이 기록한다")
    }

    @Test func failedDeletionKeepsVisibleWordAndRetryRemovesIt() async throws {
        let myBookKey = VocabBookKey(topic: .myBook, level: nil)
        let fixture = try Fixture(key: myBookKey)
        let word = try fixture.books.addVocab(bookId: fixture.myBook.id, word: "apple", meaning: "사과",
                                              bookType: .myBook, level: nil, partOfSpeech: .noun)
        await fixture.appear()

        fixture.context.failsSave = true
        await fixture.store.send(.moreTapped(word)) {
            $0.menu = .wordMenu(for: word)
            $0.menuVocabID = word.id
        }
        await fixture.store.send(.menu(.presented(.deleteTapped(word)))) {
            $0.menu = nil
        }
        await fixture.store.receive(\.deleteResponse) {
            $0.alert = .notice(TextState("삭제하지 못했어요. 다시 시도해주세요."))
        }
        #expect(fixture.state.words.map(\.word.id) == [word.id])

        fixture.context.failsSave = false
        await fixture.store.send(.alert(.dismiss)) {
            $0.alert = nil
        }
        await fixture.store.send(.moreTapped(word)) {
            $0.menu = .wordMenu(for: word)
        }
        await fixture.store.send(.menu(.presented(.deleteTapped(word)))) {
            $0.menu = nil
        }
        await fixture.store.receive(\.deleteResponse) {
            $0.words = []
        }
    }

    @Test func menuOffersEditOnlyForWordsWrittenByUser() async throws {
        let fixture = try Fixture(key: VocabBookKey(topic: .myBook, level: nil))
        let own = Vocab(id: UUID(), word: "apple", meaning: "사과", bookType: .myBook, level: nil,
                        partOfSpeech: .noun, sourceWordId: nil, createAt: testBase)
        let saved = Vocab(id: UUID(), word: "airport", meaning: "공항", bookType: .myBook, level: nil,
                          partOfSpeech: .noun, sourceWordId: UUID(), createAt: testBase)

        await fixture.store.send(.moreTapped(own)) {
            $0.menuVocabID = own.id
            $0.menu = ConfirmationDialogState(titleVisibility: .visible) {
                TextState(verbatim: "apple")
            } actions: {
                ButtonState(action: .editTapped(own)) { TextState("수정하기") }
                ButtonState(role: .destructive, action: .deleteTapped(own)) { TextState("지우기") }
                ButtonState(role: .cancel) { TextState("취소") }
            }
        }
        await fixture.store.send(.menu(.presented(.editTapped(own)))) {
            $0.menu = nil
        }
        await fixture.store.receive(\.delegate.editTapped, own)

        await fixture.store.send(.moreTapped(saved)) {
            $0.menuVocabID = saved.id
            $0.menu = ConfirmationDialogState(titleVisibility: .visible) {
                TextState(verbatim: "airport")
            } actions: {
                ButtonState(role: .destructive, action: .deleteTapped(saved)) { TextState("지우기") }
                ButtonState(role: .cancel) { TextState("취소") }
            }
        }
    }
}

/// 실제 유스케이스를 인메모리 Core Data에 올린다 — 받은 여행 단어장 2단어 + 빈 나의 단어장, 원격은 대역
@MainActor
private final class Fixture {
    let context = makeFailingSaveContext()
    let books: DefaultVocabBookRepository
    let remote = ControlledRemoteVocabBookRepository()
    let reportCount = LockIsolated(0)
    let travel: VocabBook
    let myBook: VocabBook
    let store: TestStoreOf<VocabBookDetailFeature>

    var state: VocabBookDetailFeature.State { store.state }

    init(key: VocabBookKey, state: VocabBookDetailFeature.State? = nil) throws {
        let books = DefaultVocabBookRepository(context: context)
        self.books = books
        myBook = try books.createBook(title: "my", bookType: .myBook, level: nil)
        travel = try books.createBook(title: "travel", bookType: .travel, level: .a1)
        _ = try books.addVocab(bookId: travel.id, word: "airport", meaning: "공항", bookType: .travel, level: .a1, partOfSpeech: .noun)
        _ = try books.addVocab(bookId: travel.id, word: "depart", meaning: "출발하다", bookType: .travel, level: .a1, partOfSpeech: .verb)
        let words = DefaultVocabRepository(context: context)
        let client = VocabBookDetailClient.live(
            fetchVocabsUseCase: DefaultFetchVocabsUseCase(
                vocabBookRepository: books, remoteVocabBookRepository: remote,
                learningHistoryRepository: DefaultLearningHistoryRepository(context: context)
            ),
            toggleSaveVocabUseCase: DefaultToggleSaveVocabUseCase(
                vocabBookRepository: books, vocabRepository: words, analytics: NoopAnalyticsTracker()
            ),
            deleteVocabUseCase: DefaultDeleteVocabUseCase(vocabRepository: words),
            setActiveBookUseCase: DefaultSetActiveBookUseCase(
                vocabBookRepository: books, remoteVocabBookRepository: remote, analytics: NoopAnalyticsTracker()
            ),
            isActiveBookUseCase: DefaultIsActiveBookUseCase(vocabBookRepository: books),
            reportError: { [reportCount] _ in reportCount.withValue { $0 += 1 } }
        )
        store = TestStore(initialState: state ?? VocabBookDetailFeature.State(key: key)) {
            VocabBookDetailFeature()
        } withDependencies: {
            $0.vocabBookDetailClient = client
        }
    }

    /// 화면이 나타나고 단어와 학습중 읽기가 모두 끝나기를 기다린다
    func appear() async {
        // 두 응답이 오는 순서가 정해져 있지 않으므로 이 구간만 끈다
        await store.withExhaustivity(.off) {
            await store.send(.appeared) {
                $0.isLoadingWords = true
            }.finish()
            await store.skipReceivedActions(strict: false)
        }
    }
}
