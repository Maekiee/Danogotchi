@testable import Danogotchi
import SwiftUI
import Testing

struct WaterfallColumnsTests {
    private typealias Columns = WaterfallColumns<ThemeImageViewData, EmptyView>

    @Test func itemsFillTwoColumnsAndEachGoesToShortestColumn() {
        // 첫 항목은 0열, 둘째는 비어 있는 1열, 셋째는 더 짧은 1열 아래로
        #expect(Columns.columns(heights: [100, 50, 30], spacing: 16) == [[0], [1, 2]])
    }

    @Test func tallFirstColumnKeepsReceivingItemsOnlyWhenShorter() {
        #expect(Columns.columns(heights: [20, 300, 20, 20], spacing: 16) == [[0, 2, 3], [1]])
    }

    @MainActor
    @Test func endSignalsOnArrivalAndOncePerPullPastEnd() async throws {
        var signals = 0
        let photos = (0..<20).map {
            PhotoEntity(
                id: "\($0)", width: 100, height: 100,
                urls: ImageURLEntity(raw: "", small: "", full: "", regular: "", thumb: "")
            )
        }
        let list = WaterfallColumns(
            items: photos.map(ThemeImageViewData.init(from:)), aspectRatio: \.aspectRatio
        ) { signals += 1 } cell: { _ in Color.clear }
        let host = UIHostingController(rootView: list)
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = host
        window.isHidden = false
        defer { window.isHidden = true }
        try await settle()
        let scroll = try #require(Self.scrollView(in: host.view))
        let end = scroll.contentSize.height + scroll.adjustedContentInset.bottom - scroll.bounds.height
        #expect(end > 200, "처음에는 끝이 화면 밖에 있다")
        signals = 0

        func move(to offset: CGFloat) async throws -> Int {
            scroll.contentOffset.y = offset
            try await settle()
            return signals
        }
        #expect(try await move(to: end) == 1)
        #expect(try await move(to: end - 50) == 1, "끝 근처에 머무르면 다시 알리지 않는다")
        #expect(try await move(to: end + 60) == 2, "끝에서 더 당기면 한 번 더 알린다")
        #expect(try await move(to: end + 80) == 2)
        #expect(try await move(to: end) == 2, "당긴 만큼 돌아올 때는 알리지 않는다")
        #expect(try await move(to: end + 60) == 3)
    }

    private func settle() async throws {
        try await Task.sleep(for: .milliseconds(200))
    }

    @MainActor
    private static func scrollView(in view: UIView) -> UIScrollView? {
        (view as? UIScrollView) ?? view.subviews.lazy.compactMap { scrollView(in: $0) }.first
    }
}
