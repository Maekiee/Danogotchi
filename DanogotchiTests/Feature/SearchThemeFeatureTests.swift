import ComposableArchitecture
@testable import Domain
@testable import FeatureSetup
@testable import FeatureSupport
import Foundation
import Testing

@MainActor
final class SearchThemeFeatureTests {
    private let failure = AlertState<Never>.notice(TextState("잠시후 다시 시도해주세요"))

    // MARK: - 검색

    @Test func initialLoadRunsOnceAndMapsResults() async {
        let fixture = SearchThemeFixture(requestCount: 1)
        await fixture.store.send(.appeared) {
            $0.query = "library"
            $0.loadStatus = .loading
        }
        await fixture.store.send(.appeared)
        await fulfillment(of: [fixture.requests[0]], timeout: 2)
        await fixture.receive(0, ["library"], total: 1)

        let calls = await fixture.search.calls
        #expect(calls.count == 1)
        #expect(calls.first?.query == "library")
        #expect(calls.first?.page == 1)
        #expect(!fixture.state.isEmptyResult)
        #expect(fixture.state.images.first?.rawURL == "https://example.com/library")
        #expect(fixture.state.images.first?.aspectRatio == 2)
        await fixture.store.finish()
    }

    @Test func emptyResultAndFailureAreDistinctAndNextSearchCanSucceed() async {
        let fixture = SearchThemeFixture(requestCount: 3)
        await fixture.submit("empty")
        await fulfillment(of: [fixture.requests[0]], timeout: 2)
        await fixture.receive(0, [], total: 0)
        #expect(fixture.state.isEmptyResult)

        await fixture.submit("failure")
        await fulfillment(of: [fixture.requests[1]], timeout: 2)
        await fixture.search.complete(1, with: .failure(URLError(.notConnectedToInternet)))
        await fixture.store.receive(\.searchResponse) {
            $0.loadStatus = .idle
            $0.submittedText = nil
            $0.alert = self.failure
        }
        #expect(!fixture.state.isEmptyResult)
        #expect(fixture.state.images.isEmpty)
        #expect(fixture.reportCount.value == 1, "네트워크 실패는 한 번 보고한다")

        await fixture.store.send(.alert(.dismiss)) {
            $0.alert = nil
        }
        await fixture.submit("recovered")
        await fulfillment(of: [fixture.requests[2]], timeout: 2)
        await fixture.receive(2, ["recovered"], total: 1)
        await fixture.store.finish()
    }

    @Test func failedSearchCanBeSubmittedAgainWithSameQuery() async {
        let fixture = SearchThemeFixture(requestCount: 2)
        await fixture.submit("cat")
        await fulfillment(of: [fixture.requests[0]], timeout: 2)
        await fixture.search.complete(0, with: .failure(URLError(.notConnectedToInternet)))
        await fixture.store.receive(\.searchResponse) {
            $0.loadStatus = .idle
            $0.submittedText = nil
            $0.alert = self.failure
        }
        await fixture.store.send(.alert(.dismiss)) {
            $0.alert = nil
        }

        await fixture.store.send(.appeared) // 다시 나타나도 입력한 검색어 대신 "library"를 찾지 않는다
        await fixture.store.send(.searchSubmitted) {
            $0.submittedText = "cat"
            $0.loadStatus = .loading
        }
        await fixture.store.send(.searchSubmitted) // 검색 중에는 중복 요청하지 않는다
        await fulfillment(of: [fixture.requests[1]], timeout: 2)
        await fixture.receive(1, ["cat"], total: 1)

        await fixture.store.send(.searchSubmitted) // 성공한 검색어는 다시 찾지 않는다
        let queries = await fixture.search.calls.map(\.query)
        #expect(queries == ["cat", "cat"])
        await fixture.store.finish()
    }

    @Test func failedInitialLoadRunsAgainWhenScreenReappears() async {
        let fixture = SearchThemeFixture(requestCount: 2)
        await fixture.store.send(.appeared) {
            $0.query = "library"
            $0.loadStatus = .loading
        }
        await fulfillment(of: [fixture.requests[0]], timeout: 2)
        await fixture.search.complete(0, with: .failure(URLError(.notConnectedToInternet)))
        await fixture.store.receive(\.searchResponse) {
            $0.loadStatus = .idle
            $0.query = nil
            $0.alert = self.failure
        }
        await fixture.store.send(.alert(.dismiss)) {
            $0.alert = nil
        }

        await fixture.store.send(.appeared) {
            $0.query = "library"
            $0.loadStatus = .loading
        }
        await fulfillment(of: [fixture.requests[1]], timeout: 2)
        await fixture.receive(1, ["library"], total: 1)
        let queries = await fixture.search.calls.map(\.query)
        #expect(queries == ["library", "library"])
        await fixture.store.finish()
    }

    @Test func latestSearchWinsOverLateInitialResponseAndCancelledError() async {
        let fixture = SearchThemeFixture(requestCount: 3)
        await fixture.store.send(.appeared) {
            $0.query = "library"
            $0.loadStatus = .loading
        }
        await fulfillment(of: [fixture.requests[0]], timeout: 2)
        await fixture.submit("old")
        await fulfillment(of: [fixture.requests[1]], timeout: 2)
        await fixture.submit("latest")
        await fixture.store.send(.binding(.set(\.searchText, "latest")))
        await fixture.store.send(.searchSubmitted)
        await fulfillment(of: [fixture.requests[2]], timeout: 2)
        await fixture.receive(2, ["latest"], total: 1)

        await fixture.search.complete(0, with: .success(themePhotoPage(["library"], total: 1)))
        await fixture.search.complete(1, with: .failure(DomainError.network(underlying: URLError(.cancelled))))
        await fixture.settle()
        #expect(fixture.state.images.map(\.id) == ["latest"])
        #expect(fixture.state.alert == nil)
        #expect(fixture.reportCount.value == 0, "취소는 보고하지 않는다")
        let callCount = await fixture.search.calls.count
        #expect(callCount == 3)
        await fixture.store.finish()
    }

    @Test func paginationIgnoresDuplicatesAndRetriesFailedPage() async {
        let fixture = SearchThemeFixture(requestCount: 4)
        await fixture.submit("book")
        await fulfillment(of: [fixture.requests[0]], timeout: 2)
        await fixture.receive(0, ["1"], total: 3)

        await fixture.store.send(.endReached) {
            $0.loadStatus = .loading
        }
        await fixture.store.send(.endReached)
        await fulfillment(of: [fixture.requests[1]], timeout: 2)
        await fixture.search.complete(1, with: .failure(URLError(.timedOut)))
        await fixture.store.receive(\.searchResponse) {
            $0.loadStatus = .idle
            $0.alert = self.failure
        }
        #expect(fixture.state.images.map(\.id) == ["1"])

        await fixture.store.send(.endReached) // 실패 알림을 닫기 전에는 다시 요청하지 않는다
        await fixture.store.send(.alert(.dismiss)) {
            $0.alert = nil
        }
        await fixture.store.send(.endReached) {
            $0.loadStatus = .loading
        }
        await fulfillment(of: [fixture.requests[2]], timeout: 2)
        await fixture.receive(2, ["2"], total: 3)

        await fixture.store.send(.endReached) {
            $0.loadStatus = .loading
        }
        await fulfillment(of: [fixture.requests[3]], timeout: 2)
        await fixture.receive(3, ["3"], total: 3)
        #expect(fixture.state.images.map(\.id) == ["1", "2", "3"])
        await fixture.store.send(.endReached) // 전체 개수 도달 후에는 요청하지 않는다
        let pages = await fixture.search.calls.map(\.page)
        #expect(pages == [1, 2, 2, 3])
        await fixture.store.finish()
    }

    @Test func nextPageKeepsOnlyFirstOfPhotosWithSameID() async {
        let fixture = SearchThemeFixture(requestCount: 2)
        await fixture.submit("book")
        await fulfillment(of: [fixture.requests[0]], timeout: 2)
        await fixture.receive(0, ["1", "2"], total: 5)

        await fixture.store.send(.endReached) {
            $0.loadStatus = .loading
        }
        await fulfillment(of: [fixture.requests[1]], timeout: 2)
        await fixture.receive(1, ["2", "3", "3"], total: 5, added: ["3"])
        #expect(fixture.state.images.map(\.id) == ["1", "2", "3"])
        await fixture.store.finish()
    }

    @Test func newSearchCancelsOldPageWithoutReleasingNewRequestLoadingState() async {
        let fixture = SearchThemeFixture(requestCount: 4)
        await fixture.submit("old")
        await fulfillment(of: [fixture.requests[0]], timeout: 2)
        await fixture.receive(0, ["old"], total: 2)
        await fixture.store.send(.endReached) {
            $0.loadStatus = .loading
        }
        await fulfillment(of: [fixture.requests[1]], timeout: 2)
        await fixture.submit("new")
        await fulfillment(of: [fixture.requests[2]], timeout: 2)
        await fixture.receive(2, ["new"], total: 2)
        await fixture.store.send(.endReached) {
            $0.loadStatus = .loading
        }
        await fulfillment(of: [fixture.requests[3]], timeout: 2)

        await fixture.search.complete(1, with: .success(themePhotoPage(["old page"], total: 2)))
        await fixture.settle()
        #expect(fixture.state.images.map(\.id) == ["new"])
        await fixture.store.send(.endReached) // 취소된 요청이 읽는 중 표시를 내렸다면 중복 호출된다
        await fixture.receive(3, ["new page"], total: 2)
        #expect(fixture.state.images.map(\.id) == ["new", "new page"])
        let calls = await fixture.search.calls
        #expect(calls.map(\.query) == ["old", "old", "new", "new"])
        #expect(calls.map(\.page) == [1, 2, 1, 2])
        await fixture.store.finish()
    }

    @Test func closingScreenCancelsPendingRequest() async {
        let request = TestExpectation(description: "pending request")
        let search = PendingSearches(requests: [request])
        let reportCount = LockIsolated(0)
        var store: StoreOf<SearchThemeFeature>? = Store(initialState: SearchThemeFeature.State(mode: .settings)) {
            SearchThemeFeature()
        } withDependencies: {
            $0.searchThemeClient.search = { try await search.search(query: $0, page: $1) }
            $0.searchThemeClient.reportError = { _ in reportCount.withValue { $0 += 1 } }
        }
        store?.send(.appeared)
        await fulfillment(of: [request], timeout: 2)

        store = nil
        let deadline = Date().addingTimeInterval(2)
        while await search.cancelledCalls.isEmpty, Date() < deadline {
            try? await Task.sleep(nanoseconds: 10_000_000)
        }
        let cancelled = await search.cancelledCalls
        #expect(cancelled == [0])
        await search.complete(0, with: .failure(URLError(.timedOut)))
        try? await Task.sleep(nanoseconds: 100_000_000)
        #expect(reportCount.value == 0)
    }

    // MARK: - 저장

    @Test func noSelectionOrDeselectionPreventsSaving() async {
        let fixture = SearchThemeFixture()
        await fixture.store.send(.submitButtonTapped)
        #expect(fixture.state.selectedThemeURL == nil)

        await fixture.store.send(.imageTapped(image)) {
            $0.selectedThemeURL = self.image.rawURL
        }
        await fixture.store.send(.imageTapped(image)) {
            $0.selectedThemeURL = nil
        }
        await fixture.store.send(.submitButtonTapped)
        #expect(fixture.save.rawURLs.isEmpty)
        #expect(fixture.state.saveStatus == .idle)
        await fixture.store.finish()
    }

    @Test func pendingSaveBlocksDuplicateSubmitsAndFinishesOnlyAfterSuccess() async {
        let fixture = SearchThemeFixture()
        await fixture.store.send(.imageTapped(image)) {
            $0.selectedThemeURL = self.image.rawURL
        }
        await fixture.submitAndWaitForStart()
        await fixture.store.send(.submitButtonTapped)
        await fixture.store.send(.submitButtonTapped)

        #expect(fixture.save.rawURLs == [image.rawURL])
        #expect(fixture.state.saveStatus == .saving)
        #expect(fixture.state.alert == nil)

        fixture.save.complete(.success(()))
        await fixture.store.receive(\.saveResponse) {
            $0.saveStatus = .idle
        }
        await fixture.store.receive(\.delegate.themeSaved)
        #expect(fixture.state.alert == nil)
        await fixture.store.finish()
    }

    @Test func failureClearsLoadingWithoutFinishingAndSameSelectionCanRetry() async {
        let fixture = SearchThemeFixture()
        await fixture.store.send(.imageTapped(image)) {
            $0.selectedThemeURL = self.image.rawURL
        }
        await fixture.submitAndWaitForStart()
        fixture.save.complete(.failure(CocoaError(.fileWriteOutOfSpace)))
        await fixture.store.receive(\.saveResponse) {
            $0.saveStatus = .idle
            $0.alert = self.failure
        }

        #expect(fixture.reportCount.value == 1, "저장 실패는 한 번 보고한다")
        #expect(fixture.state.selectedThemeURL == image.rawURL)

        await fixture.store.send(.alert(.dismiss)) {
            $0.alert = nil
        }
        await fixture.submitAndWaitForStart()
        #expect(fixture.save.rawURLs == [image.rawURL, image.rawURL])
        #expect(fixture.state.saveStatus == .saving)
        fixture.save.complete(.success(()))
        await fixture.store.receive(\.saveResponse) {
            $0.saveStatus = .idle
        }
        await fixture.store.receive(\.delegate.themeSaved)
        #expect(fixture.state.alert == nil)
        #expect(fixture.reportCount.value == 1)
        await fixture.store.finish()
    }

    @Test func closingScreenDuringSaveDoesNotReportLateFailure() async {
        let save = PendingSave()
        let reportCount = LockIsolated(0)
        var initialState = SearchThemeFeature.State(mode: .onboarding)
        initialState.selectedThemeURL = image.rawURL
        var store: StoreOf<SearchThemeFeature>? = Store(initialState: initialState) {
            SearchThemeFeature()
        } withDependencies: {
            $0.searchThemeClient.save = { try await save.start(rawURL: $0) }
            $0.searchThemeClient.reportError = { _ in reportCount.withValue { $0 += 1 } }
        }
        let started = TestExpectation(description: "save started")
        save.onStart = { started.fulfill() }
        store?.send(.submitButtonTapped)
        await fulfillment(of: [started], timeout: 2)

        store = nil
        save.complete(.failure(URLError(.cancelled)))
        try? await Task.sleep(nanoseconds: 200_000_000)
        #expect(reportCount.value == 0)
    }

    // MARK: - 전달

    @Test func myPhotoButtonIsForwarded() async {
        let fixture = SearchThemeFixture()
        await fixture.store.send(.myPhotoButtonTapped)
        await fixture.store.receive(\.delegate.myPhotoTapped)
        await fixture.store.finish()
    }

    private var image: ThemePhoto { themePhotoPage(["photo"], total: 1).photos[0] }
}
