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
        Group {
            if dynamicTypeSize.isAccessibilitySize {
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

    /// 접근성 글자 크기에서 겹치지 않게 위에서 아래로 쌓은 배치
    private var stacked: some View {
        VStack(spacing: AppSpacing.space12) {
            controls
            words
            stats
        }
    }

    private var words: some View {
        VStack(spacing: 6) {
            Text(title)
                .font(AppFont.display)
                .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 2)

            Text(subtitle)
                .font(AppFont.scaled(.medium, size: 18, relativeTo: .headline))
        }
        .foregroundStyle(.white)
        .multilineTextAlignment(.center)
    }

    private var controls: some View {
        HStack {
            if showsSaveButton {
                Button {
                    onSaveTap?()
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
                onSpeakerTap?()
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
        // 아이콘이 발음 중 표시 원보다 커지지 않게 한다
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }

    private var stats: some View {
        HStack(alignment: .bottom) {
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
