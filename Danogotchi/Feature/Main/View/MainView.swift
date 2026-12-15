import ComposableArchitecture
import SwiftUI

struct MainView: View {
    @Bindable var store: StoreOf<MainFeature>
    /// 내 사진 테마의 자르기 비율
    let screenAspectRatio: CGFloat
    let backgroundMaxPixelSize: Int

    var body: some View {
        ExploreVocabView(
            store: store.scope(state: \.explore, action: \.explore),
            backgroundMaxPixelSize: backgroundMaxPixelSize,
            isCovered: store.destination != nil
        )
        // fullScreenCover는 아래 화면을 접근성 트리에 남긴다. UIKit present처럼 가려진 동안 뺀다
        .fullScreenCover(
            item: $store.scope(state: \.destination, action: \.destination),
            onDismiss: { CrashReporter.screenDidAppear("ExploreVocabViewController") },
            content: { store in
                switch store.case {
                case let .library(store):
                    LibraryFlowView(store: store)
                case let .setting(store):
                    SettingFlowView(store: store, screenAspectRatio: screenAspectRatio)
                case let .calendar(store):
                    StudyStatsFlowView(store: store)
                case let .quiz(store):
                    QuizFlowView(store: store)
                case let .pet(store):
                    PetView(store: store)
                }
            }
        )
    }
}
