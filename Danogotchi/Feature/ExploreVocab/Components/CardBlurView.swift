import SwiftUI

struct CardBlurView: View {
    let title: String
    let subtitle: String
    let learningCount: Int
    let progress: Double
    let isSpeaking: Bool
    let isSaved: Bool
    let showsSaveButton: Bool
    let onSpeakerTap: () -> Void
    let onSaveTap: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let words = VStack(spacing: 6) {
            Text(title)
                .font(AppFont.display)
                .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 2)

            Text(subtitle)
                .font(AppFont.scaled(.medium, size: 18, relativeTo: .headline))
        }
        .foregroundStyle(.white)
        .multilineTextAlignment(.center)
        let controls = HStack {
            if showsSaveButton {
                Button {
                    onSaveTap()
                } label: {
                    Image(systemName: isSaved ? "bookmark.fill" : "bookmark")
                        .font(.title3)
                        .foregroundStyle(.white)
                }
                .accessibilityIdentifier("explore.save")
                .accessibilityLabel("\(title) 저장")
                .accessibilityValue(isSaved ? "저장됨" : "저장 안 됨")
            }

            Spacer()

            Button {
                onSpeakerTap()
            } label: {
                Image(systemName: "speaker.wave.2")
                    .font(.title3)
                    .foregroundStyle(isSpeaking ? AppColor.black : .white)
                    .background(
                        Circle()
                            .fill(.white)
                            .frame(width: 36, height: 36)
                            .opacity(isSpeaking ? 1 : 0)
                    )
            }
            .accessibilityIdentifier("explore.speak")
            .accessibilityLabel("\(title) 발음")
            .accessibilityValue(isSpeaking ? "발음 중" : "대기")
        }
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        let stats = HStack(alignment: .bottom) {
            Text("\(learningCount)번 학습")
                .font(AppFont.footnote)

            Spacer(minLength: AppSpacing.space8)

            HStack(alignment: .firstTextBaseline, spacing: 0) {
                Text("\(Int(progress * 100))")
                    .font(AppFont.largeDisplay)
                Text("%")
                    .font(AppFont.scaled(.bold, size: 14, relativeTo: .footnote))
            }
        }
        .foregroundStyle(.white)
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
                    progress: 0.65,
                    isSpeaking: false,
                    isSaved: false,
                    showsSaveButton: true,
                    onSpeakerTap: {},
                    onSaveTap: {}
                )

                CardBlurView(
                    title: "banana",
                    subtitle: "바나나",
                    learningCount: 3,
                    progress: 0.2,
                    isSpeaking: true,
                    isSaved: true,
                    showsSaveButton: true,
                    onSpeakerTap: {},
                    onSaveTap: {}
                )

                CardBlurView(
                    title: "cherry",
                    subtitle: "체리",
                    learningCount: 0,
                    progress: 0,
                    isSpeaking: false,
                    isSaved: false,
                    showsSaveButton: false,
                    onSpeakerTap: {},
                    onSaveTap: {}
                )
            }
            .padding(.horizontal, 28)
        }
    }
#endif
