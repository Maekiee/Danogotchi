import SwiftUI

/// 배경 사진 위에 올리는 단어 카드
struct CardBlurView: View {
    let item: LearningVocab
    let isSpeaking: Bool
    let onSpeakerTap: () -> Void
    let onSaveTap: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let words = VStack(spacing: AppSpacing.space6) {
            Text(item.cardTitle)
                .font(AppFont.display)
                .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 2)

            Text(item.cardSubtitle)
                .font(AppFont.scaled(.medium, size: 18, relativeTo: .headline))
        }
        .foregroundStyle(AppColor.white)
        .multilineTextAlignment(.center)
        let controls = HStack {
            if item.word.isSaveable {
                Button(action: onSaveTap) {
                    Image(systemName: item.isSaved ? "bookmark.fill" : "bookmark")
                        .font(.title3)
                        .foregroundStyle(AppColor.white)
                        .contentShape(Rectangle().inset(by: -AppSpacing.space16))
                }
                .accessibilityIdentifier("explore.save")
                .accessibilityLabel("\(item.cardTitle) 저장")
                .accessibilityValue(item.isSaved ? "저장됨" : "저장 안 됨")
            }

            Spacer()

            Button(action: onSpeakerTap) {
                Image(systemName: "speaker.wave.2")
                    .font(.title3)
                    .foregroundStyle(isSpeaking ? AppColor.black : AppColor.white)
                    .background(
                        Circle()
                            .fill(AppColor.white)
                            .frame(width: 36, height: 36)
                            .opacity(isSpeaking ? 1 : 0)
                    )
                    .contentShape(Rectangle().inset(by: -AppSpacing.space16))
            }
            .accessibilityIdentifier("explore.speak")
            .accessibilityLabel("\(item.cardTitle) 발음")
            .accessibilityValue(isSpeaking ? "발음 중" : "대기")
        }
        .buttonStyle(.plain)
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        let stats = HStack(alignment: .bottom) {
            Text("\(item.learningCount)번 학습")
                .font(AppFont.footnote)

            Spacer(minLength: AppSpacing.space8)

            HStack(alignment: .firstTextBaseline, spacing: 0) {
                Text("\(item.accuracyPercent)")
                    .font(AppFont.largeDisplay)
                Text("%")
                    .font(AppFont.scaled(.bold, size: 14, relativeTo: .footnote))
            }
        }
        .foregroundStyle(AppColor.white)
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
        .padding(.horizontal, AppSpacing.space18)
        .padding(.top, AppSpacing.space18)
        .padding(.bottom, AppSpacing.space20)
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
                    item: LearningVocab(word: .mock(bookType: .travel), learningCount: 12, accuracy: 0.65),
                    isSpeaking: false,
                    onSpeakerTap: {},
                    onSaveTap: {}
                )

                CardBlurView(
                    item: LearningVocab(
                        word: .mock(word: "banana", meaning: "바나나", bookType: .travel),
                        learningCount: 3, accuracy: 0.2, isSaved: true
                    ),
                    isSpeaking: true,
                    onSpeakerTap: {},
                    onSaveTap: {}
                )

                CardBlurView(
                    item: LearningVocab(word: .mock(word: "cherry", meaning: "체리"), learningCount: 0, accuracy: 0),
                    isSpeaking: false,
                    onSpeakerTap: {},
                    onSaveTap: {}
                )
            }
            .padding(.horizontal, 28)
        }
    }
#endif
