import ComposableArchitecture
import DesignSystem
import SwiftUI

struct LibraryFlowView: View {
    @Bindable var store: StoreOf<LibraryFlowFeature>

    var body: some View {
        NavigationStack(path: $store.scope(\.path, action: \.path)) {
            LibraryView(store: store.scope(\.library, action: \.library))
        } destination: { store in
            switch store.case {
            case let .bookDetail(store): VocabBookDetailView(store: store)
            case let .addVocab(store): AddVocabView(store: store)
            }
        }
        .tint(AppColor.textPrimary)
    }
}
