import ComposableArchitecture
import DesignSystem
import SwiftUI
import Util

public struct AppView: View {
    @Bindable private var store: StoreOf<AppFeature>

    public init() {
        store = Store(initialState: AppFeature.State()) { AppFeature() }
    }

    public var body: some View {
        ZStack {
            AppColor.background.ignoresSafeArea()
            switch store.scope(\.phase, action: \.phase).case {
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
        .onAppear { store.send(.appeared) }
        .onChange(of: store.visibleScreen, initial: true) { _, screen in
            if let screen { CrashReporter.screenDidAppear(screen.name) }
        }
        .alert($store.scope(\.$alert, action: \.alert))
    }
}
