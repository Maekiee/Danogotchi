import ComposableArchitecture
import SwiftUI

struct OnboardingPetNameView: View {
    private static let fieldsID = "fields"

    @Bindable var store: StoreOf<OnboardingPetNameFeature>
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    /// 온보딩이 아직 보이는 단계인지
    var isFlowActive: () -> Bool = { true }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if dynamicTypeSize.isAccessibilitySize {
                ScrollViewReader { proxy in
                    ScrollView { fields.id(Self.fieldsID) }
                        .scrollBounceBehavior(.basedOnSize)
                        .scrollIndicators(.hidden)
                        // 작은 기기에서 키보드에 밀린 오류 문구를 보여 준다
                        .onChange(of: store.errorMessage) { proxy.scrollTo(Self.fieldsID, anchor: .bottom) }
                }
                .padding(.bottom, AppSpacing.space20)
            } else {
                fields
                Spacer(minLength: AppSpacing.space20)
            }
            // 키보드가 올라오면 그 위에 놓인다
            PrimaryFillButton(title: String(localized: "완료")) { store.send(.doneButtonTapped) }
                .disabled(!store.isDoneEnabled)
                .accessibilityIdentifier("petName.done")
        }
        .padding(.top, AppSpacing.space32)
        .padding([.horizontal, .bottom], AppSpacing.space20)
        .background(AppColor.background)
        .toolbar(.hidden, for: .navigationBar)
        .onAppear {
            // 온보딩이 메인으로 바뀔 때 SwiftUI가 이 화면을 한 번 더 만들었다 지운다. 그때는 기록하지 않는다
            if isFlowActive() { CrashReporter.screenDidAppear("OnboardingPetNameViewController") }
        }
        .alert($store.scope(state: \.alert, action: \.alert))
    }

    private var fields: some View {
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

#if DEBUG
    #Preview("OnboardingPetNameView") {
        OnboardingPetNameView(
            store: Store(initialState: OnboardingPetNameFeature.State(petType: .sprout, name: "abcdefghijk")) {
                OnboardingPetNameFeature()
            }
        )
    }
#endif
