import ComposableArchitecture
import SwiftUI

public struct OnboardingFlowView: View {
    @Bindable var store: StoreOf<OnboardingFlowFeature>

    public init(store: StoreOf<OnboardingFlowFeature>) {
        self.store = store
    }

    public var body: some View {
        NavigationStack(path: $store.scope(\.path, action: \.path)) {
            switch store.scope(\.root, action: \.root).case {
            case let .interest(store): OnboardingInterestView(store: store)
            case let .eggSelection(store): EggSelectionView(store: store)
            }
        } destination: { store in
            switch store.case {
            case let .searchTheme(store): SearchThemeView(store: store)
            case let .eggSelection(store): EggSelectionView(store: store)
            case let .petName(store): OnboardingPetNameView(store: store)
            }
        }
        .fullScreenCover(
            item: $store.scope(\.$photoTheme, action: \.photoTheme),
            onDismiss: {
                store.send(.photoThemeDismissed)
            },
            content: { store in
                NavigationStack {
                    PhotoThemeView(store: store)
                }
            }
        )
        .alert($store.scope(\.$alert, action: \.alert))
    }
}
