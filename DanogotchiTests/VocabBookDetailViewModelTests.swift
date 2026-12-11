import CoreData
@testable import Danogotchi
import Foundation
import RxCocoa
import RxSwift
import Testing

@MainActor
final class VocabBookDetailViewModelTests {
    @Test func appearLoadsBookWordsAndActiveState() async throws {
        let screen = try BookDetailTestScreen(key: travelA1)
        screen.appear.accept(())
        await waitUntil { !screen.words.isEmpty }
        #expect(screen.words.map(\.word.word) == ["airport", "depart"])
        #expect(screen.words.map(\.isSaved) == [false, false])
        #expect(screen.isActive == false)

        try screen.books.setActive(id: screen.travel.id, isActive: true)
        screen.appear.accept(())
        #expect(screen.isActive == true)
        #expect(screen.alerts.isEmpty)
        #expect(screen.remote.fetchedKeys.isEmpty)
    }

    @Test func startLearningActivatesBookInPlace() async throws {
        let screen = try BookDetailTestScreen(key: travelA1)
        screen.appear.accept(())
        screen.startLearning.accept(())
        #expect(screen.isLoading == true)
        await waitUntil { screen.isLoading == false }
        #expect(screen.isActive == true)
        #expect(try (screen.books.readActiveBooks().map(\.id)) == [screen.travel.id])
        #expect(screen.alerts.isEmpty)
    }

    @Test func tappingLearningAgainTurnsOffAndKeepsWords() async throws {
        let screen = try BookDetailTestScreen(key: travelA1)
        try screen.books.setActive(id: screen.myBook.id, isActive: true)
        try screen.books.setActive(id: screen.travel.id, isActive: true)
        screen.appear.accept(())
        #expect(screen.isActive == true)

        screen.startLearning.accept(())
        await waitUntil { screen.isLoading == false }

        #expect(screen.isActive == false)
        // 다른 학습중 단어장은 그대로, 끈 단어장의 단어는 남는다
        #expect(try (screen.books.readActiveBooks().map(\.id)) == [screen.myBook.id])
        #expect(try (screen.books.fetchVocabs(inBookId: screen.travel.id).count) == 2)
        #expect(screen.alerts.isEmpty)
    }

    @Test func startLearningFailureAlertsAndKeepsInactive() async throws {
        let screen = try BookDetailTestScreen(key: travelA1)
        screen.appear.accept(())
        screen.context.failsSave = true
        screen.startLearning.accept(())
        await waitUntil { screen.isLoading == false }
        #expect(screen.isActive == false)
        #expect(screen.alerts == [String(localized: "단어장 상태를 변경하거나 불러오지 못했어요. 다시 시도해주세요.")])
        #expect(try screen.books.readActiveBooks().isEmpty)
    }

    @Test func notDownloadedBookReadsServerOnceThroughReappearAndStartLearning() async throws {
        let screen = try BookDetailTestScreen(key: businessA1)
        let serverWords = makeServerVocabs(businessA1, words: ["meeting", "invoice"])
        screen.remote.vocabs[businessA1] = serverWords

        screen.appear.accept(())
        #expect(screen.isLoadingWords == true)
        await waitUntil { !screen.words.isEmpty }
        #expect(screen.isLoadingWords == false)
        #expect(screen.words.map(\.word.id) == serverWords.map(\.id))
        #expect(screen.isActive == false)
        #expect(try (screen.books.readBookSummary(key: businessA1)) == nil)

        // 다시 나타나도 받아 둔 단어를 쓴다
        screen.appear.accept(())
        await waitUntil { screen.isLoadingWords == false }
        #expect(screen.words.map(\.word.id) == serverWords.map(\.id))

        screen.startLearning.accept(())
        await waitUntil { screen.isLoading == false }
        #expect(screen.isActive == true)
        let book = try #require(try screen.books.readBookSummary(key: businessA1))
        #expect(try (screen.books.fetchVocabs(inBookId: book.id).map(\.id)) == serverWords.map(\.id))
        #expect(screen.remote.fetchedKeys == [businessA1])
        #expect(screen.alerts.isEmpty)
    }

    @Test func startLearningWhileWordsLoadReadsServerOnce() async throws {
        let screen = try BookDetailTestScreen(key: businessA1)
        let serverWords = makeServerVocabs(businessA1, words: ["meeting", "invoice"])
        screen.remote.vocabs[businessA1] = serverWords

        // 단어 읽기가 끝나기 전에 누른다
        screen.appear.accept(())
        screen.startLearning.accept(())
        await waitUntil { screen.isLoading == false }

        #expect(screen.isActive == true)
        let book = try #require(try screen.books.readBookSummary(key: businessA1))
        #expect(try (screen.books.fetchVocabs(inBookId: book.id).map(\.id)) == serverWords.map(\.id))
        #expect(screen.remote.fetchedKeys == [businessA1], "읽는 중인 단어를 기다려 서버를 다시 읽지 않는다")
    }

    @Test func serverReadFailureAlerts() async throws {
        let screen = try BookDetailTestScreen(key: businessA1)
        screen.remote.vocabsError = URLError(.notConnectedToInternet)

        screen.appear.accept(())
        await waitUntil { !screen.alerts.isEmpty }

        #expect(screen.words.isEmpty)
        #expect(screen.alerts.first == String(localized: "단어를 불러오지 못했어요. 다시 시도해주세요."))
        #expect(screen.reporter.errors.count == 1, "단어 읽기 실패는 한 번 보고한다 — 오프라인 거르기는 CrashReportPolicy 몫")
    }

    @Test func saveToggleUpdatesOnlyThatWordAndPersists() async throws {
        let screen = try BookDetailTestScreen(key: travelA1)
        screen.appear.accept(())
        await waitUntil { !screen.words.isEmpty }
        let airport = screen.words[0]

        screen.save.accept(airport)
        #expect(screen.words.map(\.isSaved) == [true, false])
        #expect(try (screen.books.findVocab(inBookId: screen.myBook.id, sourceWordId: airport.word.id)) != nil)

        screen.save.accept(screen.words[0])
        #expect(screen.words.map(\.isSaved) == [false, false])
        #expect(try (screen.books.findVocab(inBookId: screen.myBook.id, sourceWordId: airport.word.id)) == nil)
        #expect(screen.alerts.isEmpty)
    }

    @Test func saveFailureAlertsAndLeavesListUnchanged() async throws {
        let screen = try BookDetailTestScreen(key: travelA1)
        screen.appear.accept(())
        await waitUntil { !screen.words.isEmpty }
        screen.context.failsSave = true
        screen.save.accept(screen.words[0])
        #expect(screen.words.map(\.isSaved) == [false, false])
        #expect(screen.alerts == [String(localized: "저장하지 못했어요. 다시 시도해주세요.")])
        #expect(screen.reporter.errors.isEmpty, "저장 실패는 saveOrRollback이 기록한다")
    }
}

private final class ErrorRecorder {
    private(set) var errors: [Error] = []
    func record(_ error: Error) { errors.append(error) }
}

/// 실제 유스케이스를 인메모리 Core Data에 올린다 — 받은 여행 단어장 2단어 + 빈 나의 단어장, 원격은 대역
@MainActor
private final class BookDetailTestScreen {
    let context = makeFailingSaveContext()
    let books: DefaultVocabBookRepository
    let remote = ControlledRemoteVocabBookRepository()
    let reporter = ErrorRecorder()
    let travel: VocabBook
    let myBook: VocabBook
    let appear = PublishRelay<Void>()
    let save = PublishRelay<VocabDisplayInfo>()
    let delete = PublishRelay<Vocab>()
    let startLearning = PublishRelay<Void>()
    private(set) var words: [VocabDisplayInfo] = []
    private(set) var isActive: Bool?
    private(set) var isLoadingWords: Bool?
    private(set) var isLoading: Bool?
    private(set) var alerts: [String] = []
    private let viewModel: VocabBookDetailViewModel
    private let bag = DisposeBag()

    init(key: VocabBookKey) throws {
        books = DefaultVocabBookRepository(context: context)
        myBook = try books.createBook(title: "my", bookType: .myBook, level: nil)
        travel = try books.createBook(title: "travel", bookType: .travel, level: .a1)
        _ = try books.addVocab(bookId: travel.id, word: "airport", meaning: "공항", bookType: .travel, level: .a1, partOfSpeech: .noun)
        _ = try books.addVocab(bookId: travel.id, word: "depart", meaning: "출발하다", bookType: .travel, level: .a1, partOfSpeech: .verb)
        let wordsRepository = DefaultVocabRepository(context: context)
        viewModel = VocabBookDetailViewModel(
            key: key,
            fetchVocabsUseCase: DefaultFetchVocabsUseCase(vocabBookRepository: books, remoteVocabBookRepository: remote,
                                                          learningHistoryRepository: DefaultLearningHistoryRepository(context: context)),
            toggleSaveVocabUseCase: DefaultToggleSaveVocabUseCase(
                vocabBookRepository: books,
                vocabRepository: wordsRepository,
                analytics: NoopAnalyticsTracker()
            ),
            deleteVocabUseCase: DefaultDeleteVocabUseCase(vocabRepository: wordsRepository),
            setActiveBookUseCase: DefaultSetActiveBookUseCase(
                vocabBookRepository: books,
                remoteVocabBookRepository: remote,
                analytics: NoopAnalyticsTracker()
            ),
            isActiveBookUseCase: DefaultIsActiveBookUseCase(vocabBookRepository: books),
            reportError: { [reporter] in reporter.record($0) }
        )
        let output = viewModel.transform(input: .init(
            viewWillAppear: appear.asObservable(), saveVocabTrigger: save.asObservable(),
            deleteVocabTrigger: delete.asObservable(), startLearningTrigger: startLearning.asObservable()
        ))
        output.vocabList.drive(onNext: { [weak self] in self?.words = $0 }).disposed(by: bag)
        output.isActiveBook.drive(onNext: { [weak self] in self?.isActive = $0 }).disposed(by: bag)
        output.isLoadingWords.drive(onNext: { [weak self] in self?.isLoadingWords = $0 }).disposed(by: bag)
        output.isLoading.drive(onNext: { [weak self] in self?.isLoading = $0 }).disposed(by: bag)
        output.alertMessage.emit(onNext: { [weak self] in self?.alerts.append($0) }).disposed(by: bag)
    }
}
