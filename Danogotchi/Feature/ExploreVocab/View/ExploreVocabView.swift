import ComposableArchitecture
import SwiftUI

struct ExploreVocabView: View {
    @Bindable var store: StoreOf<ExploreVocabFeature>
    let backgroundMaxPixelSize: Int
    /// 전체 화면으로 띄운 흐름에 가려져 있는지
    let isCovered: Bool

    @State private var themeImage: CGImage?

    var body: some View {
        ZStack {
            ExploreBackground(themeImage: themeImage)
            WordCardPager(ids: store.items.map(\.word.id)) { index in
                ExploreWordCard(store: store, item: store.items[index])
            }
            // fullScreenCover는 아래 화면을 접근성 트리에 남긴다. 띄운 화면의 같은 단어와 섞이지 않게 카드를 뺀다
            .accessibilityHidden(isCovered)
            ExploreMenuButtons(store: store)
        }
        .onAppear {
            CrashReporter.screenDidAppear("ExploreVocabViewController")
            store.send(.refresh)
        }
        .task { await store.send(.task).finish() }
        .task(id: store.themeImageFileURL) { await loadThemeImage() }
        .alert($store.scope(state: \.alert, action: \.alert))
    }

    /// 메인 스레드 밖에서 디코드한 뒤 교차 전환으로 바꾼다
    private func loadThemeImage() async {
        guard let fileURL = store.themeImageFileURL else {
            themeImage = nil
            return
        }
        let image = await Self.decode(fileURL: fileURL, maxPixelSize: backgroundMaxPixelSize)
        guard !Task.isCancelled, let image else { return }
        themeImage = image
    }

    @concurrent private static func decode(fileURL: URL, maxPixelSize: Int) async -> CGImage? {
        ImageDecoder.decode(fileURL: fileURL, maxPixelSize: maxPixelSize)
    }
}
