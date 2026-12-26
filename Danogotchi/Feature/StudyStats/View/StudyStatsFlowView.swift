import ComposableArchitecture
import SwiftUI

public struct StudyStatsFlowView: View {
    @Bindable private var store: StoreOf<StudyStatsFlowFeature>

    public init(store: StoreOf<StudyStatsFlowFeature>) {
        self.store = store
    }

    public var body: some View {
        NavigationStack(path: $store.scope(\.path, action: \.path)) {
            CalendarView(store: store.scope(\.calendar, action: \.calendar))
        } destination: { store in
            switch store.case {
            case let .stats(store): StudyStatsView(store: store)
            case let .words(store): StudyStatsWordListView(store: store)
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
