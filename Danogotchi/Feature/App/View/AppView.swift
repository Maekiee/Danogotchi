import ComposableArchitecture
import SwiftUI

struct AppView: View {
    @Bindable var store: StoreOf<AppFeature>
    /// 내 사진 테마의 자르기 비율
    let screenAspectRatio: CGFloat
    let backgroundMaxPixelSize: Int

    var body: some View {
        ZStack {
            AppColor.background.ignoresSafeArea()
            switch store.scope(state: \.phase, action: \.phase).case {
            case .preparing, .failed:
                EmptyView()
            case let .onboarding(onboardingStore):
                OnboardingFlowView(
                    store: onboardingStore,
                    screenAspectRatio: screenAspectRatio,
                    isActive: { [store] in store.phase.is(\.onboarding) }
                )
                .transition(.opacity)
            case let .main(store):
                MainView(store: store, screenAspectRatio: screenAspectRatio, backgroundMaxPixelSize: backgroundMaxPixelSize)
                    .transition(.opacity)
            }
        }
        .task { store.send(.task) }
        .alert($store.scope(state: \.alert, action: \.alert))
    }
}
