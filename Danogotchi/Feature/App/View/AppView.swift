import ComposableArchitecture
import SwiftUI

struct AppView: View {
    @Bindable var store: StoreOf<AppFeature>

    var body: some View {
        ZStack {
            AppColor.background.ignoresSafeArea()
            switch store.scope(state: \.phase, action: \.phase).case {
            case .preparing, .failed:
                EmptyView()
            case let .onboarding(onboardingStore):
                OnboardingFlowView(
                    store: onboardingStore,
                    isActive: { [store] in store.phase.is(\.onboarding) }
                )
                .transition(.opacity)
            case let .main(store):
                MainView(store: store)
                    .transition(.opacity)
            }
        }
        .task { store.send(.task) }
        .alert($store.scope(state: \.alert, action: \.alert))
    }
}
