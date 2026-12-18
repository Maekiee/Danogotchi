import SwiftUI

struct CardBlurView: View {
    var title: String = ""
    var subtitle: String = ""
    var learningCount: Int = 0
    var progress: Double = 0.0
    var isSpeaking: Bool = false
    var isSaved: Bool = false
    var showsSaveButton: Bool = true
    var onSpeakerTap: (() -> Void)?
    var onSaveTap: (() -> Void)?

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let words = CardBlurWords(title: title, subtitle: subtitle)
        let controls = CardBlurControls(
            title: title,
            isSpeaking: isSpeaking,
            isSaved: isSaved,
            showsSaveButton: showsSaveButton,
            onSpeakerTap: onSpeakerTap,
            onSaveTap: onSaveTap
        )
        let stats = CardBlurStats(learningCount: learningCount, progress: progress)
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                // 겹치지 않게 위에서 아래로 쌓은 배치
                let stacked = VStack(spacing: AppSpacing.space12) {
                    controls
                    words
                    stats
                }
                // 긴 단어가 주어진 높이를 넘으면 글자를 줄인다
                ViewThatFits(in: .vertical) {
                    stacked
                    stacked.dynamicTypeSize(...DynamicTypeSize.accessibility3)
                    stacked.dynamicTypeSize(...DynamicTypeSize.accessibility1)
                }
            } else {
                ZStack {
                    words
                    VStack(spacing: 0) {
                        controls
                        Spacer()
                        stats
                    }
                }
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 18)
        .padding(.bottom, 20)
        .frame(height: dynamicTypeSize.isAccessibilitySize ? nil : 180)
        .frame(maxWidth: .infinity)
        // 사진 위 오버레이라 라이트·다크에서 같게 보이도록 라이트로 고정
        .background {
            Rectangle()
                .fill(.ultraThinMaterial)
                .environment(\.colorScheme, .light)
        }
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.radius20))
    }
}

// MARK: - Preview

#if DEBUG
    #Preview("CardBlurView") {
        ZStack {
            LinearGradient(
                colors: [.orange, .pink, .indigo],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: AppSpacing.space16) {
                CardBlurView(
                    title: "apple",
                    subtitle: "사과",
                    learningCount: 12,
                    progress: 0.65
                )

                CardBlurView(
                    title: "banana",
                    subtitle: "바나나",
                    learningCount: 3,
                    progress: 0.2,
                    isSpeaking: true,
                    isSaved: true
                )

                CardBlurView(
                    title: "cherry",
                    subtitle: "체리",
                    learningCount: 0,
                    progress: 0,
                    showsSaveButton: false
                )
            }
            .padding(.horizontal, 28)
        }
    }
#endif
