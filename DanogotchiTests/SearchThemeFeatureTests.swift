import ComposableArchitecture
@testable import Danogotchi
import Foundation
import Testing

@MainActor
final class SearchThemeFeatureTests {
    private let failure = AlertState<Never>.notice(TextState("잠시후 다시 시도해주세요"))

    // MARK: - 검색

    @Test func initialLoadRunsOnceAndMapsResults() async {
        let fixture = Fixture(requestCount: 1)
        await fixture.store.send(.appeared) {
            $0.query = "library"
            $0.isLoading = true
        }
        await fixture.store.send(.appeared)
        await fulfillment(of: [fixture.requests[0]], timeout: 2)
        await fixture.receive(0, ["library"], total: 1)

        let calls = await fixture.search.calls
        #expect(calls.count == 1)
        #expect(calls.first?.query == "library")
        #expect(calls.first?.page == 1)
        #expect(!fixture.state.isEmptyResult)
        #expect(fixture.state.images.first?.themeImageUrl == "https://example.com/library")
        #expect(fixture.state.images.first?.aspectRatio == 2)
    }

    @Test func emptyResultAndFailureAreDistinctAndNextSearchCanSucceed() async {
        let fixture = Fixture(requestCount: 3)
        await fixture.submit("empty")
        await fulfillment(of: [fixture.requests[0]], timeout: 2)
        await fixture.receive(0, [], total: 0)
        #expect(fixture.state.isEmptyResult)

        await fixture.submit("failure")
        await fulfillment(of: [fixture.requests[1]], timeout: 2)
        await fixture.search.complete(1, with: .failure(URLError(.notConnectedToInternet)))
        await fixture.store.receive(\.searchResponse) {
            $0.isLoading = false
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
    }

    @Test func failedSearchCanBeSubmittedAgainWithSameQuery() async {
        let fixture = Fixture(requestCount: 2)
        await fixture.submit("cat")
        await fulfillment(of: [fixture.requests[0]], timeout: 2)
        await fixture.search.complete(0, with: .failure(URLError(.notConnectedToInternet)))
        await fixture.store.receive(\.searchResponse) {
            $0.isLoading = false
            $0.submittedText = nil
            $0.alert = self.failure
        }
        await fixture.store.send(.alert(.dismiss)) {
            $0.alert = nil
        }

        await fixture.store.send(.appeared) // 다시 나타나도 입력한 검색어 대신 "library"를 찾지 않는다
        await fixture.store.send(.searchSubmitted) {
            $0.submittedText = "cat"
            $0.isLoading = true
        }
        await fixture.store.send(.searchSubmitted) // 검색 중에는 중복 요청하지 않는다
        await fulfillment(of: [fixture.requests[1]], timeout: 2)
        await fixture.receive(1, ["cat"], total: 1)

        await fixture.store.send(.searchSubmitted) // 성공한 검색어는 다시 찾지 않는다
        await fixture.settle()
        let queries = await fixture.search.calls.map(\.query)
        #expect(queries == ["cat", "cat"])
    }

    @Test func failedInitialLoadRunsAgainWhenScreenReappears() async {
        let fixture = Fixture(requestCount: 2)
        await fixture.store.send(.appeared) {
            $0.query = "library"
            $0.isLoading = true
        }
        await fulfillment(of: [fixture.requests[0]], timeout: 2)
        await fixture.search.complete(0, with: .failure(URLError(.notConnectedToInternet)))
        await fixture.store.receive(\.searchResponse) {
            $0.isLoading = false
            $0.query = nil
            $0.alert = self.failure
        }
        await fixture.store.send(.alert(.dismiss)) {
            $0.alert = nil
        }

        await fixture.store.send(.appeared) {
            $0.query = "library"
            $0.isLoading = true
        }
        await fulfillment(of: [fixture.requests[1]], timeout: 2)
        await fixture.receive(1, ["library"], total: 1)
        let queries = await fixture.search.calls.map(\.query)
        #expect(queries == ["library", "library"])
    }

    @Test func latestSearchWinsOverLateInitialResponseAndCancelledError() async {
        let fixture = Fixture(requestCount: 3)
        await fixture.store.send(.appeared) {
            $0.query = "library"
            $0.isLoading = true
        }
        await fulfillment(of: [fixture.requests[0]], timeout: 2)
        await fixture.submit("old")
        await fulfillment(of: [fixture.requests[1]], timeout: 2)
        await fixture.submit("latest")
        // 같은 검색어의 중복 요청 방지
        await fixture.store.send(.binding(.set(\.searchText, "latest")))
        await fixture.store.send(.searchSubmitted)
        await fulfillment(of: [fixture.requests[2]], timeout: 2)
        await fixture.receive(2, ["latest"], total: 1)

        // 취소된 요청은 늦게 끝나도 화면을 바꾸지 않는다
        await fixture.search.complete(0, with: .success(photos(["library"], total: 1)))
        // ApiClient가 취소 에러를 감싸더라도 무시해야 한다
        await fixture.search.complete(1, with: .failure(NetworkError.unknown(URLError(.cancelled))))
        await fixture.settle()
        #expect(fixture.state.images.map(\.id) == ["latest"])
        #expect(fixture.state.alert == nil)
        #expect(fixture.reportCount.value == 0, "취소는 보고하지 않는다")
        let callCount = await fixture.search.calls.count
        #expect(callCount == 3)
    }

    @Test func paginationIgnoresDuplicatesAndRetriesFailedPage() async {
        let fixture = Fixture(requestCount: 4)
        await fixture.submit("book")
        await fulfillment(of: [fixture.requests[0]], timeout: 2)
        await fixture.receive(0, ["1"], total: 3)

        await fixture.store.send(.endReached) {
            $0.isLoading = true
        }
        await fixture.store.send(.endReached)
        await fulfillment(of: [fixture.requests[1]], timeout: 2)
        await fixture.search.complete(1, with: .failure(URLError(.timedOut)))
        await fixture.store.receive(\.searchResponse) {
            $0.isLoading = false
            $0.alert = self.failure
        }
        #expect(fixture.state.images.map(\.id) == ["1"])

        await fixture.store.send(.alert(.dismiss)) {
            $0.alert = nil
        }
        await fixture.store.send(.endReached) {
            $0.isLoading = true
        }
        await fulfillment(of: [fixture.requests[2]], timeout: 2)
        await fixture.receive(2, page: 2, ["2"], total: 3)

        await fixture.store.send(.endReached) {
            $0.isLoading = true
        }
        await fulfillment(of: [fixture.requests[3]], timeout: 2)
        await fixture.receive(3, page: 3, ["3"], total: 3)
        #expect(fixture.state.images.map(\.id) == ["1", "2", "3"])
        await fixture.store.send(.endReached) // 전체 개수 도달 후에는 요청하지 않는다
        let pages = await fixture.search.calls.map(\.page)
        #expect(pages == [1, 2, 2, 3])
    }

    @Test func nextPageKeepsOnlyFirstOfPhotosWithSameID() async {
        let fixture = Fixture(requestCount: 2)
        await fixture.submit("book")
        await fulfillment(of: [fixture.requests[0]], timeout: 2)
        await fixture.receive(0, ["1", "2"], total: 5)

        await fixture.store.send(.endReached) {
            $0.isLoading = true
        }
        await fulfillment(of: [fixture.requests[1]], timeout: 2)
        await fixture.receive(1, page: 2, ["2", "3", "3"], total: 5, added: ["3"])
        #expect(fixture.state.images.map(\.id) == ["1", "2", "3"])
    }

    @Test func newSearchCancelsOldPageWithoutReleasingNewRequestLoadingState() async {
        let fixture = Fixture(requestCount: 4)
        await fixture.submit("old")
        await fulfillment(of: [fixture.requests[0]], timeout: 2)
        await fixture.receive(0, ["old"], total: 2)
        await fixture.store.send(.endReached) {
            $0.isLoading = true
        }
        await fulfillment(of: [fixture.requests[1]], timeout: 2)
        await fixture.submit("new")
        await fulfillment(of: [fixture.requests[2]], timeout: 2)
        await fixture.receive(2, ["new"], total: 2)
        await fixture.store.send(.endReached) {
            $0.isLoading = true
        }
        await fulfillment(of: [fixture.requests[3]], timeout: 2)

        // 취소된 이전 쪽은 늦게 와도 목록에 붙지 않는다
        await fixture.search.complete(1, with: .success(photos(["old page"], total: 2)))
        await fixture.settle()
        #expect(fixture.state.images.map(\.id) == ["new"])
        await fixture.store.send(.endReached) // 취소된 요청이 읽는 중 표시를 내렸다면 중복 호출된다
        await fixture.receive(3, page: 2, ["new page"], total: 2)
        #expect(fixture.state.images.map(\.id) == ["new", "new page"])
        let calls = await fixture.search.calls
        #expect(calls.map(\.query) == ["old", "old", "new", "new"])
        #expect(calls.map(\.page) == [1, 2, 1, 2])
    }

    @Test func closingScreenCancelsPendingRequest() async {
        let request = TestExpectation(description: "pending request")
        let search = ControlledSearchRepository(requests: [request])
        let reportCount = LockIsolated(0)
        var store: StoreOf<SearchThemeFeature>? = Store(initialState: SearchThemeFeature.State(mode: .settings)) {
            SearchThemeFeature()
        } withDependencies: {
            $0.searchThemeClient = .live(
                searchThemeUseCase: DefaultSearchThemeUseCase(repository: search),
                saveThemeUseCase: ControlledSaveThemeUseCase(),
                reportError: { _ in reportCount.withValue { $0 += 1 } }
            )
        }
        store?.send(.appeared)
        await fulfillment(of: [request], timeout: 2)

        // 화면이 닫혀 Store가 해제되면 요청이 취소된다 — effect가 막 시작한 때에는 한 박자 늦게 닿는다
        store = nil
        let deadline = Date().addingTimeInterval(2)
        while await search.cancelledCalls.isEmpty, Date() < deadline {
            try? await Task.sleep(nanoseconds: 10_000_000)
        }
        let cancelled = await search.cancelledCalls
        #expect(cancelled == [0])
        // 그 뒤에 온 응답은 보고하지 않는다
        await search.complete(0, with: .failure(URLError(.timedOut)))
        try? await Task.sleep(nanoseconds: 100_000_000)
        #expect(reportCount.value == 0)
    }

    // MARK: - 저장

    @Test func noSelectionOrDeselectionPreventsSaving() async {
        let fixture = Fixture()
        await fixture.store.send(.submitButtonTapped)
        #expect(fixture.state.selectedThemeURL == nil)

        await fixture.store.send(.imageTapped(image)) {
            $0.selectedThemeURL = self.image.themeImageUrl
        }
        // 같은 사진을 다시 누르면 선택이 풀린다
        await fixture.store.send(.imageTapped(image)) {
            $0.selectedThemeURL = nil
        }
        await fixture.store.send(.submitButtonTapped)
        await fixture.settle()
        #expect(fixture.save.rawURLs.isEmpty)
        #expect(!fixture.state.isSaving)
    }

    @Test func pendingSaveBlocksDuplicateSubmitsAndFinishesOnlyAfterSuccess() async {
        let fixture = Fixture()
        await fixture.store.send(.imageTapped(image)) {
            $0.selectedThemeURL = self.image.themeImageUrl
        }
        await fixture.submitAndWaitForStart()
        await fixture.store.send(.submitButtonTapped)
        await fixture.store.send(.submitButtonTapped)

        #expect(fixture.save.rawURLs == [image.themeImageUrl])
        #expect(fixture.state.isSaving)
        #expect(fixture.state.alert == nil)

        fixture.save.complete(.success(()))
        await fixture.store.receive(\.saveResponse) {
            $0.isSaving = false
        }
        await fixture.store.receive(\.delegate.themeSaved)
        #expect(fixture.state.alert == nil)
    }

    @Test func failureClearsLoadingWithoutFinishingAndSameSelectionCanRetry() async {
        let fixture = Fixture()
        await fixture.store.send(.imageTapped(image)) {
            $0.selectedThemeURL = self.image.themeImageUrl
        }
        await fixture.submitAndWaitForStart()
        fixture.save.complete(.failure(CocoaError(.fileWriteOutOfSpace)))
        await fixture.store.receive(\.saveResponse) {
            $0.isSaving = false
            $0.alert = self.failure
        }

        #expect(fixture.reportCount.value == 1, "저장 실패는 한 번 보고한다")
        #expect(fixture.state.selectedThemeURL == image.themeImageUrl)

        await fixture.store.send(.alert(.dismiss)) {
            $0.alert = nil
        }
        await fixture.submitAndWaitForStart()
        #expect(fixture.save.rawURLs == [image.themeImageUrl, image.themeImageUrl])
        #expect(fixture.state.isSaving)
        fixture.save.complete(.success(()))
        await fixture.store.receive(\.saveResponse) {
            $0.isSaving = false
        }
        await fixture.store.receive(\.delegate.themeSaved)
        #expect(fixture.state.alert == nil)
        #expect(fixture.reportCount.value == 1)
    }

    @Test func closingScreenDuringSaveDoesNotReportLateFailure() async {
        let save = ControlledSaveThemeUseCase()
        let reportCount = LockIsolated(0)
        var initialState = SearchThemeFeature.State(mode: .onboarding)
        initialState.selectedThemeURL = image.themeImageUrl
        var store: StoreOf<SearchThemeFeature>? = Store(initialState: initialState) {
            SearchThemeFeature()
        } withDependencies: {
            $0.searchThemeClient = .live(
                searchThemeUseCase: DefaultSearchThemeUseCase(repository: ControlledSearchRepository(requests: [])),
                saveThemeUseCase: save,
                reportError: { _ in reportCount.withValue { $0 += 1 } }
            )
        }
        let started = TestExpectation(description: "save started")
        save.onStart = { started.fulfill() }
        store?.send(.submitButtonTapped)
        await fulfillment(of: [started], timeout: 2)

        // 화면이 닫혀 Store가 해제된 뒤 저장이 실패로 끝난다
        store = nil
        save.complete(.failure(URLError(.cancelled)))
        try? await Task.sleep(nanoseconds: 200_000_000)
        #expect(reportCount.value == 0)
    }

    // MARK: - 전달

    @Test func myPhotoButtonIsForwarded() async {
        let fixture = Fixture()
        await fixture.store.send(.myPhotoButtonTapped)
        await fixture.store.receive(\.delegate.myPhotoTapped)
    }

    private var image: ThemeImageViewData {
        ThemeImageViewData(from: photos(["photo"], total: 1).results[0])
    }
}

private func photos(_ ids: [String], total: Int) -> SearchPhotoEntity {
    SearchPhotoEntity(total: total, totalPages: total, results: ids.map {
        PhotoEntity(id: $0, width: 100, height: 200, urls: ImageURLEntity(
            raw: "https://example.com/\($0)", small: "small", full: "full", regular: "regular", thumb: "thumb"
        ))
    })
}

@MainActor
private final class Fixture {
    let requests: [TestExpectation]
    let search: ControlledSearchRepository
    let save = ControlledSaveThemeUseCase()
    let reportCount = LockIsolated(0)
    let store: TestStoreOf<SearchThemeFeature>

    var state: SearchThemeFeature.State { store.state }

    init(requestCount: Int = 0) {
        let requests = (0..<requestCount).map { TestExpectation(description: "request \($0)") }
        self.requests = requests
        let search = ControlledSearchRepository(requests: requests)
        self.search = search
        let client = SearchThemeClient.live(
            searchThemeUseCase: DefaultSearchThemeUseCase(repository: search),
            saveThemeUseCase: save,
            reportError: { [reportCount] _ in reportCount.withValue { $0 += 1 } }
        )
        store = TestStore(initialState: SearchThemeFeature.State(mode: .onboarding)) {
            SearchThemeFeature()
        } withDependencies: {
            $0.searchThemeClient = client
        }
    }

    /// 검색어를 넣고 키보드의 완료를 누른다
    func submit(_ query: String) async {
        await store.send(.binding(.set(\.searchText, query))) {
            $0.searchText = query
        }
        await store.send(.searchSubmitted) {
            $0.submittedText = query
            $0.query = query
            $0.isLoading = true
            $0.nextPage = 1
            $0.totalCount = 0
            $0.images = []
            $0.isEmptyResult = false
        }
    }

    /// 조회를 성공시키고 응답을 받는다. added는 목록에 새로 붙는 사진, 없으면 응답 전체
    func receive(_ index: Int, page: Int = 1, _ ids: [String], total: Int, added: [String]? = nil) async {
        await search.complete(index, with: .success(photos(ids, total: total)))
        await store.receive(\.searchResponse) {
            $0.isLoading = false
            $0.totalCount = total
            $0.nextPage = page + 1
            $0.images += photos(added ?? ids, total: total).results.map(ThemeImageViewData.init(from:))
            $0.isEmptyResult = $0.images.isEmpty
        }
    }

    /// 저장은 effect 안에서 시작되므로 시작될 때까지 기다린다
    func submitAndWaitForStart() async {
        let started = TestExpectation(description: "save started")
        save.onStart = { started.fulfill() }
        await store.send(.submitButtonTapped) {
            $0.isSaving = true
        }
        await fulfillment(of: [started], timeout: 2)
    }

    /// 늦게 온 응답이 처리될 시간을 준다 — 처리된 액션이 있으면 Store가 실패로 알린다
    func settle() async {
        try? await Task.sleep(nanoseconds: 100_000_000)
    }
}

/// 취소를 무시하고 응답하는 서버도 재현할 수 있도록 continuation을 직접 완료한다
private actor ControlledSearchRepository: SearchThemeRepository {
    private let requests: [TestExpectation]
    private var pending: [Int: CheckedContinuation<SearchPhotoEntity, Error>] = [:]
    private(set) var calls: [(query: String, page: Int)] = []
    private(set) var cancelledCalls: [Int] = []

    init(requests: [TestExpectation]) {
        self.requests = requests
    }

    func searchPhotos(query: String, page: Int) async throws -> SearchPhotoEntity {
        let index = calls.count
        calls.append((query, page))
        guard index < requests.count else {
            Issue.record("Unexpected request: \(query), page \(page)")
            throw CancellationError()
        }
        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                pending[index] = continuation
                requests[index].fulfill()
            }
        } onCancel: {
            Task { await self.markCancelled(index) }
        }
    }

    private func markCancelled(_ index: Int) { cancelledCalls.append(index) }

    func complete(_ index: Int, with result: Result<SearchPhotoEntity, Error>) {
        guard let continuation = pending.removeValue(forKey: index) else {
            Issue.record("No pending request at index \(index)")
            return
        }
        continuation.resume(with: result)
    }
}

/// 저장 완료 시점을 테스트가 직접 정하도록 continuation을 붙잡아 둔다
private final class ControlledSaveThemeUseCase: SaveThemeUseCase {
    private(set) var rawURLs: [String] = []
    private var pending: CheckedContinuation<Void, Error>?
    var onStart: (@Sendable () -> Void)?

    func execute(rawUrl: String) async throws {
        rawURLs.append(rawUrl)
        #expect(pending == nil, "A pending save must not be replaced by another submit")
        try await withCheckedThrowingContinuation { continuation in
            pending = continuation
            onStart?()
            onStart = nil
        }
    }

    func complete(_ result: Result<Void, Error>) {
        guard let pending else {
            Issue.record("No pending save")
            return
        }
        self.pending = nil
        pending.resume(with: result)
    }
}
