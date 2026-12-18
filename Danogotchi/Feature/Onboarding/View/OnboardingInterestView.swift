import ComposableArchitecture
import SwiftUI

struct OnboardingInterestView: View {
    @Bindable var store: StoreOf<OnboardingInterestFeature>
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if !dynamicTypeSize.isAccessibilitySize { OnboardingInterestHeader() }
            OnboardingInterestTopics(store: store)
            Button(String(localized: "다음")) { store.send(.nextButtonTapped) }
                .buttonStyle(.primaryFill)
                .disabled(!store.isNextEnabled)
                .accessibilityIdentifier("interest.next")
                .padding(.top, AppSpacing.space16)
        }
        .padding(.top, AppSpacing.space32)
        .padding([.horizontal, .bottom], AppSpacing.space20)
        .background(AppColor.background)
        .toolbar(.hidden, for: .navigationBar)
        .onAppear { CrashReporter.screenDidAppear("OnboardingInterestViewController") }
        .alert($store.scope(state: \.alert, action: \.alert))
    }
}

#if DEBUG
    #Preview("OnboardingInterestView") {
        OnboardingInterestView(
            store: Store(initialState: OnboardingInterestFeature.State(selectedTopic: .travel)) {
                OnboardingInterestFeature()
            }
        )
    }
#endif
