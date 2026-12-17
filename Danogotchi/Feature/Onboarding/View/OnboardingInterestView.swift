import ComposableArchitecture
import SwiftUI

struct OnboardingInterestView: View {
    @Bindable var store: StoreOf<OnboardingInterestFeature>
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if !dynamicTypeSize.isAccessibilitySize { header }
            topics
            PrimaryFillButton(title: String(localized: "다음")) { store.send(.nextButtonTapped) }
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

    private var header: some View {
        VStack(alignment: .leading, spacing: AppSpacing.space8) {
            Text("관심 있는 주제를 골라주세요")
                .font(AppFont.screenTitle)
                .foregroundStyle(AppColor.textPrimary)
            Text("선택한 주제로 학습을 시작해요. 나중에 언제든 바꿀 수 있어요.")
                .font(AppFont.footnote)
                .foregroundStyle(AppColor.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.bottom, AppSpacing.space24)
    }

    private var topics: some View {
        ScrollView {
            VStack(spacing: 0) {
                // 접근성 글자 크기에서는 제목이 길어 주제와 함께 스크롤한다
                if dynamicTypeSize.isAccessibilitySize { header }
                FlowLayout(spacing: AppSpacing.space8, lineSpacing: AppSpacing.space12) {
                    ForEach(store.topics, id: \.self) { topic in
                        let isSelected = topic == store.selectedTopic
                        Button {
                            store.send(.topicTapped(topic))
                        } label: {
                            InterestChip(topic: topic, isSelected: isSelected)
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("interest.cell.\(topic.rawValue)")
                        .accessibilityAddTraits(isSelected ? .isSelected : [])
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollIndicators(.hidden)
        .overlay {
            if store.isLoading {
                ProgressView()
                    .controlSize(.large)
                    .tint(AppColor.textPrimary)
            }
        }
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
