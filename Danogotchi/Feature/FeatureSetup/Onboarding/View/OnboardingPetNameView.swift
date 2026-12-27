import ComposableArchitecture
import DesignSystem
import Domain
import SwiftUI

struct OnboardingPetNameView: View {
    private static let fieldsID = "fields"

    @Bindable var store: StoreOf<OnboardingPetNameFeature>
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if dynamicTypeSize.isAccessibilitySize {
                ScrollViewReader { proxy in
                    ScrollView { OnboardingPetNameFields(store: store).id(Self.fieldsID) }
                        .scrollBounceBehavior(.basedOnSize)
                        .scrollIndicators(.hidden)
                        .onChange(of: store.errorMessage) { proxy.scrollTo(Self.fieldsID, anchor: .bottom) }
                }
                .padding(.bottom, AppSpacing.space20)
            } else {
                OnboardingPetNameFields(store: store)
                Spacer(minLength: AppSpacing.space20)
            }
            Button(String(localized: "완료")) { store.send(.doneButtonTapped) }
                .buttonStyle(.primaryFill)
                .disabled(!store.isDoneEnabled)
                .accessibilityIdentifier("petName.done")
        }
        .padding(.top, AppSpacing.space32)
        .padding([.horizontal, .bottom], AppSpacing.space20)
        .background(AppColor.background)
        .toolbar(.hidden, for: .navigationBar)
        .alert($store.scope(\.$alert, action: \.alert))
    }
}

#if DEBUG
    #Preview("OnboardingPetNameView") {
        OnboardingPetNameView(
            store: Store(initialState: OnboardingPetNameFeature.State(petType: .sprout, name: "abcdefghijk")) {
                OnboardingPetNameFeature()
            }
        )
    }
#endif
