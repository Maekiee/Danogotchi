import ComposableArchitecture
import SwiftUI

/// 어두운 머티리얼 캡슐의 학습하기 버튼
struct ExploreStartLearningButton: View {
    let store: StoreOf<ExploreVocabFeature>

    var body: some View {
        Button {
            store.send(.startLearningButtonTapped)
        } label: {
            HStack(spacing: AppSpacing.space4) {
                Image(systemName: "graduationcap")
                    .font(.system(size: 18, weight: .medium))
                    .accessibilityHidden(true)
                Text("학습하기")
                    .font(AppFont.label)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .foregroundStyle(AppColor.white)
            .padding(.leading, AppSpacing.space12)
            .padding(.trailing, AppSpacing.space16)
            .frame(minHeight: AppSpacing.space24 * 2)
            .background(AppColor.black.opacity(0.25), in: Capsule())
            .background {
                Capsule()
                    .fill(.regularMaterial)
                    .environment(\.colorScheme, .dark)
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("explore.startLearning")
    }
}
