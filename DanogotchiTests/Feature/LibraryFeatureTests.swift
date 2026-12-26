import ComposableArchitecture
@testable import Domain
@testable import FeatureLibrary
@testable import FeatureSupport
import Foundation
import Testing

@MainActor
final class LibraryFeatureTests {
    private let myBook = VocabBookStatus(key: VocabBookKey(topic: .myBook, level: nil), isActive: false)
    private let travel = VocabBookStatus(key: travelA1, isActive: false)
    private let travelRemote = RemoteVocabBook(key: travelA1, wordCount: 2, order: 0)

    @Test func localAndServerBooksShowAndServerListIsFetchedOncePerScreen() async {
        let (remoteBooks, continuation) = AsyncStream.makeStream(of: [RemoteVocabBook].self)
        let fetchCount = LockIsolated(0)
        let store = makeStore {
            $0.fetchBooks = { [myBook, travel] in $0.isEmpty ? [myBook] : [myBook, travel] }
            $0.fetchRemoteBooks = {
                fetchCount.withValue { $0 += 1 }
                for await books in remoteBooks { return books }
                throw CancellationError()
            }
        }

        await store.send(.appeared) {
            $0.remoteBooksStatus = .fetching
        }
        await store.receive(\.booksResponse.success) {
            $0.books = [self.myBook]
        }
        continuation.yield([travelRemote])
        await store.receive(\.remoteBooksResponse.success) {
            $0.remoteBooksStatus = .idle
            $0.remoteBooks = [self.travelRemote]
        }
        await store.receive(\.booksResponse.success) {
            $0.books = [self.myBook, self.travel]
        }

        await store.send(.appeared)
        await store.receive(\.booksResponse.success)
        #expect(fetchCount.value == 1)
        await store.finish()
    }

    @Test func failedServerListIsReportedOnceAndRetriesOnNextAppear() async {
        let result = LockIsolated(Result<[RemoteVocabBook], Error>.failure(URLError(.notConnectedToInternet)))
        let reportCount = LockIsolated(0)
        let store = makeStore(state: LibraryFeature.State(books: [myBook])) {
            $0.fetchBooks = { [myBook, travel] in $0.isEmpty ? [myBook] : [myBook, travel] }
            $0.fetchRemoteBooks = { try result.value.get() }
            $0.reportError = { _ in reportCount.withValue { $0 += 1 } }
        }

        await appear(store) { $0.remoteBooksStatus == .idle }
        #expect(store.state.books == [myBook])
        #expect(store.state.alert == nil)
        #expect(reportCount.value == 1, "서버 목록 실패는 알림 없이 한 번 보고한다")

        result.setValue(.success([travelRemote]))
        await appear(store) { $0.books == [self.myBook, self.travel] }
        #expect(reportCount.value == 1)
        await store.finish()
    }

    @Test func appearingWhileServerListLoadsDoesNotFetchAgain() async {
        let store = makeStore(state: LibraryFeature.State(remoteBooksStatus: .fetching)) {
            $0.fetchBooks = { [myBook] _ in [myBook] }
        }

        await store.send(.appeared)
        await store.receive(\.booksResponse.success) {
            $0.books = [self.myBook]
        }
        await store.finish()
    }

    @Test func readFailureKeepsPreviousLibraryAndNextRefreshStillWorks() async {
        let result = LockIsolated(Result<[VocabBookStatus], Error>.failure(CocoaError(.fileReadUnknown)))
        let reportCount = LockIsolated(0)
        let store = makeStore(state: LibraryFeature.State(books: [travel], remoteBooks: [])) {
            $0.fetchBooks = { _ in try result.value.get() }
            $0.reportError = { _ in reportCount.withValue { $0 += 1 } }
        }

        await store.send(.appeared)
        await store.receive(\.booksResponse.failure) {
            $0.alert = .notice(TextState("단어장을 불러오지 못했어요. 다시 시도해주세요."))
        }
        #expect(store.state.books == [travel])
        #expect(reportCount.value == 1, "읽기 실패는 한 번 보고한다")

        await store.send(.alert(.dismiss)) {
            $0.alert = nil
        }
        result.setValue(.success([]))
        await store.send(.appeared)
        await store.receive(\.booksResponse.success) {
            $0.books = []
        }
        await store.finish()
    }

    @Test func libraryRefreshesWhenActiveBookChangesElsewhere() async {
        let (changes, continuation) = AsyncStream.makeStream(of: Void.self)
        let activeTravel = VocabBookStatus(key: travelA1, isActive: true)
        let store = makeStore(state: LibraryFeature.State(books: [travel], remoteBooks: [])) {
            $0.activeBookChanges = { changes }
            $0.fetchBooks = { _ in [activeTravel] }
        }

        let task = await store.send(.task)
        continuation.yield()
        await store.receive(\.activeBookChanged)
        await store.receive(\.booksResponse.success) {
            $0.books = [activeTravel]
        }
        await task.cancel()
        await store.finish()
    }

    @Test func tapsAreForwardedToFlow() async {
        let store = makeStore()
        await store.send(.bookButtonTapped(travelA1))
        await store.receive(\.delegate.openBook, travelA1)
        await store.send(.closeButtonTapped)
        await store.receive(\.delegate.close)
        await store.finish()
    }

    /// 로컬 읽기와 서버 목록 읽기는 끝나는 순서가 정해져 있지 않으므로 이 구간만 끈다
    private func appear(_ store: TestStoreOf<LibraryFeature>, until condition: (LibraryFeature.State) -> Bool) async {
        await store.withExhaustivity(.off) {
            await store.send(.appeared)
            await store.waitUntil(condition)
        }
    }

    private func makeStore(
        state: LibraryFeature.State = LibraryFeature.State(), _ update: (inout LibraryClient) -> Void = { _ in }
    ) -> TestStoreOf<LibraryFeature> {
        TestStore(initialState: state) {
            LibraryFeature()
        } withDependencies: {
            update(&$0.libraryClient)
        }
    }
}
