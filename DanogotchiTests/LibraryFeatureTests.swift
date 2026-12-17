import ComposableArchitecture
@testable import Danogotchi
import Foundation
import Testing

@MainActor
final class LibraryFeatureTests {
    @Test func localAndServerBooksShowAndServerListIsFetchedOncePerScreen() async throws {
        let books = DefaultVocabBookRepository(context: makeInMemoryContext())
        let myBook = try books.createBook(title: "my", bookType: .myBook, level: nil)
        let remote = ControlledRemoteVocabBookRepository()
        remote.books = .success([RemoteVocabBook(key: travelA1, wordCount: 2, order: 0)])
        let store = makeStore(books: books, remote: remote)

        await appear(store) { $0.books.map(\.key) == [myBook.key, travelA1] }

        // 다시 나타나거나 학습중이 바뀌어도 서버 목록은 다시 읽지 않는다
        await store.send(.appeared)
        await store.receive(\.booksResponse.success)
        try books.setActive(id: myBook.id, isActive: true)
        await store.receive(\.activeBookChanged)
        await store.receive(\.booksResponse.success) {
            $0.books = [
                VocabBookCardInfo(key: myBook.key, isActive: true), VocabBookCardInfo(key: travelA1, isActive: false)
            ]
        }
        #expect(remote.fetchBooksCount == 1)
        await store.skipInFlightEffects()
    }

    @Test func failedServerListShowsLocalBooksAndRetriesOnNextAppear() async throws {
        let books = DefaultVocabBookRepository(context: makeInMemoryContext())
        let myBook = try books.createBook(title: "my", bookType: .myBook, level: nil)
        let remote = ControlledRemoteVocabBookRepository()
        remote.books = .failure(URLError(.notConnectedToInternet))
        let reportCount = LockIsolated(0)
        let store = makeStore(books: books, remote: remote, reportError: { _ in reportCount.withValue { $0 += 1 } })

        await appear(store) { !$0.isFetchingRemoteBooks && $0.books.map(\.key) == [myBook.key] }
        #expect(remote.fetchBooksCount == 1)
        #expect(store.state.alert == nil)
        // 오프라인 거르기는 CrashReportPolicy 몫이라 화면은 실패를 그대로 넘긴다
        #expect(reportCount.value == 1, "서버 목록 실패는 알림 없이 한 번 보고한다")

        // 실패한 요청이 끝난 뒤 나타나면 다시 받는다
        remote.books = .success([RemoteVocabBook(key: travelA1, wordCount: 2, order: 0)])
        await appear(store) { $0.books.map(\.key) == [myBook.key, travelA1] }
        #expect(remote.fetchBooksCount == 2)
        await store.skipInFlightEffects()
    }

    @Test func appearingWhileServerListLoadsDoesNotFetchAgain() async throws {
        let books = DefaultVocabBookRepository(context: makeInMemoryContext())
        let myBook = try books.createBook(title: "my", bookType: .myBook, level: nil)
        let remote = ControlledRemoteVocabBookRepository()
        let store = makeStore(state: LibraryFeature.State(isFetchingRemoteBooks: true), books: books, remote: remote)

        await store.send(.appeared)
        await store.receive(\.booksResponse.success) {
            $0.books = [VocabBookCardInfo(key: myBook.key, isActive: false)]
        }
        #expect(remote.fetchBooksCount == 0)
        await store.skipInFlightEffects()
    }

    @Test func readFailureKeepsPreviousLibraryAndNextRefreshStillWorks() async {
        let useCase = ControlledBookListUseCase()
        let reportCount = LockIsolated(0)
        // 서버 목록을 이미 받아 로컬만 읽는 상태
        let store = TestStore(initialState: LibraryFeature.State(remoteBooks: [])) {
            LibraryFeature()
        } withDependencies: {
            $0.libraryClient = .live(useCase: useCase, reportError: { _ in reportCount.withValue { $0 += 1 } })
        }
        let book = VocabBookCardInfo(key: travelA1, isActive: true)
        useCase.result = .success([book])
        await store.send(.appeared)
        await store.receive(\.booksResponse.success) {
            $0.books = [book]
        }

        useCase.result = .failure(CocoaError(.fileReadUnknown))
        await store.send(.appeared)
        await store.receive(\.booksResponse.failure) {
            $0.alert = .notice(TextState("단어장을 불러오지 못했어요. 다시 시도해주세요."))
        }
        #expect(store.state.books == [book])
        #expect(reportCount.value == 1, "읽기 실패는 한 번 보고한다")

        await store.send(.alert(.dismiss)) {
            $0.alert = nil
        }
        useCase.result = .success([])
        await store.send(.appeared)
        await store.receive(\.booksResponse.success) {
            $0.books = []
        }
        await store.skipInFlightEffects()
    }

    @Test func libraryRefreshesWhenActiveBookChangesElsewhere() async throws {
        let books = DefaultVocabBookRepository(context: makeInMemoryContext())
        let travel = try books.createBook(title: "travel", bookType: .travel, level: .a1)
        let life = try books.createBook(title: "life", bookType: .life, level: .a1)
        try books.setActive(id: travel.id, isActive: true)
        // 서버 목록을 이미 받아 로컬만 읽는 상태
        let store = makeStore(
            state: LibraryFeature.State(remoteBooks: []), books: books, remote: ControlledRemoteVocabBookRepository()
        )
        await store.send(.appeared)
        await store.receive(\.booksResponse.success) {
            $0.books = [
                VocabBookCardInfo(key: travel.key, isActive: true), VocabBookCardInfo(key: life.key, isActive: false)
            ]
        }

        // 단어장 상세 화면이 학습 단어장을 추가한 상황
        try books.setActive(id: life.id, isActive: true)
        await store.receive(\.activeBookChanged)
        await store.receive(\.booksResponse.success) {
            $0.books = [
                VocabBookCardInfo(key: travel.key, isActive: true), VocabBookCardInfo(key: life.key, isActive: true)
            ]
        }
        await store.skipInFlightEffects()
    }

    @Test func tapsAreForwardedToFlow() async {
        let store = TestStore(initialState: LibraryFeature.State()) { LibraryFeature() }
        await store.send(.bookTapped(travelA1))
        await store.receive(\.delegate.openBook, travelA1)
        await store.send(.closeButtonTapped)
        await store.receive(\.delegate.close)
    }

    /// 로컬 읽기와 서버 목록 읽기는 끝나는 순서가 정해져 있지 않으므로 이 구간만 끈다
    private func appear(_ store: TestStoreOf<LibraryFeature>, until condition: (LibraryFeature.State) -> Bool) async {
        await store.withExhaustivity(.off) {
            await store.send(.appeared)
            await store.waitUntil(condition)
        }
    }

    private func makeStore(
        state: LibraryFeature.State = LibraryFeature.State(),
        books: DefaultVocabBookRepository,
        remote: ControlledRemoteVocabBookRepository,
        reportError: @escaping @Sendable (Error) -> Void = { _ in }
    ) -> TestStoreOf<LibraryFeature> {
        TestStore(initialState: state) {
            LibraryFeature()
        } withDependencies: {
            $0.libraryClient = .live(
                useCase: DefaultFetchVocabBooksUseCase(vocabBookRepository: books, remoteVocabBookRepository: remote),
                reportError: reportError
            )
        }
    }
}

private final class ControlledBookListUseCase: FetchVocabBooksUseCase {
    var result: Result<[VocabBookCardInfo], Error> = .success([])
    var activeBookChanged: AsyncStream<Void> { AsyncStream { _ in } }
    func fetchRemoteBooks() async throws -> [RemoteVocabBook] { [] }
    func execute(remoteBooks _: [RemoteVocabBook]) throws -> [VocabBookCardInfo] { try result.get() }
}
