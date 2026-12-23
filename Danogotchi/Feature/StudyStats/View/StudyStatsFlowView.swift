import ComposableArchitecture
import SwiftUI

struct StudyStatsFlowView: View {
    @Bindable var store: StoreOf<StudyStatsFlowFeature>

    var body: some View {
        NavigationStack(path: $store.scope(\.path, action: \.path)) {
            CalendarView(store: store.scope(\.calendar, action: \.calendar))
        } destination: { pathStore in
            switch pathStore.case {
            case let .stats(store):
                StudyStatsView(store: store)
            case let .words(store):
                StudyStatsWordListView(store: store)
            }
        }
        .sheet(item: $store.wordDetail) { detail in
            Group {
                if detail.isDaily {
                    CalendarWordDetailView(word: detail.word)
                } else {
                    StudyStatsWordDetailView(word: detail.word)
                }
            }
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
    }
}
