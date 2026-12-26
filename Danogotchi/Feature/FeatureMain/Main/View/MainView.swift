import ComposableArchitecture
import FeatureLibrary
import FeatureQuiz
import FeatureSetup
import FeatureStudyStats
import SwiftUI

struct MainView: View {
    @Bindable var store: StoreOf<MainFeature>

    var body: some View {
        ExploreVocabView(
            store: store.scope(\.explore, action: \.explore),
            isCovered: store.destination != nil
        )
        .fullScreenCover(
            item: $store.scope(\.$destination, action: \.destination),
            content: { store in
                switch store.case {
                case let .library(store):
                    LibraryFlowView(store: store)
                case let .setting(store):
                    SettingFlowView(store: store)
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
