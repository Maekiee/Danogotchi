import ComposableArchitecture
import SwiftUI

struct OnboardingFlowView: View {
    @Bindable var store: StoreOf<OnboardingFlowFeature>
    let screenAspectRatio: CGFloat
    var isActive: () -> Bool = { true }

    var body: some View {
        NavigationStack(path: $store.scope(state: \.path, action: \.path)) {
            switch store.scope(state: \.root, action: \.root).case {
            case let .interest(store): OnboardingInterestView(store: store)
            case let .eggSelection(store): EggSelectionView(store: store)
            }
        } destination: { store in
            switch store.case {
            case let .searchTheme(store): SearchThemeView(store: store)
            case let .eggSelection(store): EggSelectionView(store: store)
            case let .petName(store): OnboardingPetNameView(store: store, isFlowActive: isActive)
            }
        }
        .fullScreenCover(
            item: $store.scope(state: \.photoTheme, action: \.photoTheme),
            onDismiss: {
                CrashReporter.screenDidAppear("SearchThemeViewController")
                store.send(.photoThemeDismissed)
            },
            content: { store in
                NavigationStack {
                    PhotoThemeView(store: store, targetAspectRatio: screenAspectRatio)
                }
            }
        )
        .alert($store.scope(state: \.alert, action: \.alert))
    }
}
