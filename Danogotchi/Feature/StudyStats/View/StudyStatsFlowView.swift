import ComposableArchitecture
import SwiftUI

struct StudyStatsFlowView: View {
    @Bindable var store: StoreOf<StudyStatsFlowFeature>

    var body: some View {
        NavigationStack(path: $store.scope(state: \.path, action: \.path)) {
            CalendarView(store: store.scope(state: \.calendar, action: \.calendar))
        } destination: { pathStore in
            switch pathStore.case {
            case let .stats(store):
                StudyStatsView(store: store)
            case let .words(words):
                StudyStatsWordListView(
                    words: words,
                    onSelect: { store.send(.wordTapped($0)) },
                    onClose: { store.send(.closeButtonTapped) }
                )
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
