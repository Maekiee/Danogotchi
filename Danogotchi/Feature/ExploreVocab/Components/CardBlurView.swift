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
                let stacked = VStack(spacing: AppSpacing.space12) {
                    controls
                    words
                    stats
                }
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
