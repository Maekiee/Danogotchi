import ComposableArchitecture
import DesignSystem
import SwiftUI

/// 제목·이름 입력 칸·오류 문구
struct OnboardingPetNameFields: View {
    @Bindable var store: StoreOf<OnboardingPetNameFeature>

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("이름을 지어주세요")
                .font(AppFont.screenTitle)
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
        }
    }
}
