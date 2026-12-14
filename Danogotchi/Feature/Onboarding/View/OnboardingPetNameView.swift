import ComposableArchitecture
import SwiftUI

struct OnboardingPetNameView: View {
    @Bindable var store: StoreOf<OnboardingPetNameFeature>

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("이름을 지어주세요")
                .font(AppFont.font(.semibold, size: 28))
                .foregroundStyle(AppColor.textPrimary)
            RoundedTextField(placeholder: String(localized: "이름"), text: $store.name)
                .accessibilityIdentifier("petName.field")
                .padding(.top, AppSpacing.space24)
            if let message = store.errorMessage {
                Text(verbatim: message)
                    .font(AppFont.footnote)
                    .foregroundStyle(AppColor.error)
                    .accessibilityIdentifier("petName.error")
                    .padding(.top, AppSpacing.space8)
                    .padding(.horizontal, AppSpacing.space4)
            }
            Spacer(minLength: AppSpacing.space20)
            // 키보드가 올라오면 그 위에 놓인다
            PrimaryFillButton(title: String(localized: "완료")) { store.send(.doneButtonTapped) }
                .disabled(!store.isDoneEnabled)
                .accessibilityIdentifier("petName.done")
        }
        .padding(.top, AppSpacing.space32)
        .padding([.horizontal, .bottom], AppSpacing.space20)
        .background(AppColor.background)
        .toolbar(.hidden, for: .navigationBar)
        .onAppear { CrashReporter.screenDidAppear("OnboardingPetNameViewController") }
        .alert($store.scope(state: \.alert, action: \.alert))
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
