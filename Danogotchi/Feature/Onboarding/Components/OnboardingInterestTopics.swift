import ComposableArchitecture
import SwiftUI

/// 주제 칩 목록, 읽는 동안 진행 표시를 겹쳐 보인다
struct OnboardingInterestTopics: View {
    let store: StoreOf<OnboardingInterestFeature>
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                // 접근성 글자 크기에서는 제목이 길어 주제와 함께 스크롤한다
                if dynamicTypeSize.isAccessibilitySize { OnboardingInterestHeader() }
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
