import ComposableArchitecture
@testable import Domain
@testable import FeatureSetup
import Foundation
import Testing

func themePhotoPage(_ ids: [String], total: Int) -> ThemePhotoPage {
    ThemePhotoPage(total: total, photos: ids.map {
        ThemePhoto(id: $0, width: 100, height: 200, rawURL: "https://example.com/\($0)", smallURL: "small")
    })
}

@MainActor
final class SearchThemeFixture {
    let requests: [TestExpectation]
    let search: PendingSearches
    let save = PendingSave()
    let reportCount = LockIsolated(0)
    let store: TestStoreOf<SearchThemeFeature>

    var state: SearchThemeFeature.State { store.state }

    init(requestCount: Int = 0) {
        let requests = (0..<requestCount).map { TestExpectation(description: "request \($0)") }
        self.requests = requests
        let search = PendingSearches(requests: requests)
        self.search = search
        let save = save
        let reportCount = reportCount
        store = TestStore(initialState: SearchThemeFeature.State(mode: .onboarding)) {
            SearchThemeFeature()
        } withDependencies: {
            $0.searchThemeClient.search = { try await search.search(query: $0, page: $1) }
            $0.searchThemeClient.save = { try await save.start(rawURL: $0) }
            $0.searchThemeClient.reportError = { _ in reportCount.withValue { $0 += 1 } }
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
            $0.loadStatus = .loading
            $0.nextPage = 1
            $0.totalCount = 0
            $0.images = []
            $0.isEmptyResult = false
        }
    }

    /// 조회를 성공시키고 응답을 받는다. added는 목록에 새로 붙는 사진, 없으면 응답 전체
    func receive(_ index: Int, _ ids: [String], total: Int, added: [String]? = nil) async {
        await search.complete(index, with: .success(themePhotoPage(ids, total: total)))
        await store.receive(\.searchResponse) {
            $0.loadStatus = .idle
            $0.totalCount = total
            $0.nextPage += 1
            $0.images += themePhotoPage(added ?? ids, total: total).photos
            $0.isEmptyResult = $0.images.isEmpty
        }
    }

    /// 저장은 effect 안에서 시작되므로 시작될 때까지 기다린다
    func submitAndWaitForStart() async {
        let started = TestExpectation(description: "save started")
        save.onStart = { started.fulfill() }
        await store.send(.submitButtonTapped) {
            $0.saveStatus = .saving
        }
        await fulfillment(of: [started], timeout: 2)
    }

    /// 늦게 온 응답이 처리될 시간을 준다 — 처리된 액션이 있으면 Store가 실패로 알린다
    func settle() async {
        try? await Task.sleep(nanoseconds: 100_000_000)
    }
}
