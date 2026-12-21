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
                OnboardingFlowView(store: onboardingStore)
                    .transition(.opacity)
            case let .main(store):
                MainView(store: store)
                    .transition(.opacity)
            }
        }
        .task { store.send(.task) }
        .onChange(of: store.visibleScreen, initial: true) { _, screen in
            if let screen { CrashReporter.screenDidAppear(screen.name) }
        }
        .alert($store.scope(state: \.alert, action: \.alert))
    }
}
