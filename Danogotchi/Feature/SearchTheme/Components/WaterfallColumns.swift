import SwiftUI

/// 항목을 그때 가장 짧은 열에 놓는 2열 스크롤 목록
struct WaterfallColumns<Item: Identifiable, Cell: View>: View {
    let items: [Item]
    /// 항목의 세로 ÷ 가로
    let aspectRatio: (Item) -> CGFloat
    /// 목록 끝이 화면 아래 100pt 안으로 들어올 때마다 한 번 부른다
    let onEndReached: () -> Void
    @ViewBuilder let cell: (Item) -> Cell

    @State private var isNearEnd = false

    private let spacing = AppSpacing.space16
    private let margin = AppSpacing.space8
    private let scrollSpace = "waterfall"

    var body: some View {
        GeometryReader { proxy in
            let width = max((proxy.size.width - margin * 2 - spacing) / 2, 0)
            let columns = Self.columns(heights: items.map { width * aspectRatio($0) }, spacing: spacing)
            ScrollView {
                HStack(alignment: .top, spacing: spacing) {
                    ForEach(columns.indices, id: \.self) { column in
                        LazyVStack(spacing: spacing) {
                            ForEach(columns[column].map { items[$0] }) { item in
                                cell(item)
                                    .frame(width: width, height: width * aspectRatio(item))
                            }
                        }
                        .frame(width: width)
                    }
                }
                .padding(margin)
                // lazy 스택은 화면 밖 칸도 미리 만들어 칸의 onAppear로는 끝을 알 수 없다
                .background {
                    GeometryReader { content in
                        Color.clear.preference(
                            key: ContentBottomKey.self, value: content.frame(in: .named(scrollSpace)).maxY
                        )
                    }
                }
            }
            .coordinateSpace(.named(scrollSpace))
            .scrollIndicators(.hidden)
            .onPreferenceChange(ContentBottomKey.self) { bottom in
                let isNear = bottom < proxy.size.height + 100
                if isNear != isNearEnd { isNearEnd = isNear }
            }
            .onChange(of: isNearEnd) { _, isNear in
                if isNear { onEndReached() }
            }
        }
    }

    /// 열마다 들어가는 항목 번호. 높이가 같은 열이면 앞 열에 놓는다
    static func columns(heights: [CGFloat], spacing: CGFloat, count: Int = 2) -> [[Int]] {
        var columns = [[Int]](repeating: [], count: count)
        var bottoms = [CGFloat](repeating: 0, count: count)
        for (index, height) in heights.enumerated() {
            let column = bottoms.firstIndex(of: bottoms.min() ?? 0) ?? 0
            columns[column].append(index)
            bottoms[column] += height + spacing
        }
        return columns
    }
}

/// 스크롤 좌표에서 본 목록 내용의 아래 끝
private struct ContentBottomKey: PreferenceKey {
    static let defaultValue: CGFloat = 0

    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}
