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
}
