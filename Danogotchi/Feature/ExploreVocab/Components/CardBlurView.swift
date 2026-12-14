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
    
    var body: some View {
        ZStack {
            VStack(spacing: 6) {
                Text(title)
                    .font(Font(AppFont.display))
                    .lineLimit(2)

                Text(subtitle)
                    .font(Font(AppFont.font(.medium, size: 18)))
            }
            .foregroundStyle(.white)
            .multilineTextAlignment(.center)

            VStack(spacing: 0) {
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
                            .foregroundStyle(isSpeaking ? Color(AppColor.black) : .white)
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

                Spacer()

                HStack(alignment: .bottom) {
                    Text("\(learningCount)번 학습")
                        .font(Font(AppFont.footnote))

                    Spacer(minLength: AppSpacing.space8)

                    HStack(alignment: .firstTextBaseline, spacing: 0) {
                        Text("\(Int(progress * 100))")
                            .font(Font(AppFont.largeDisplay))
                        Text("%")
                            .font(Font(AppFont.font(.bold, size: 14)))
                    }
                }
                .foregroundStyle(.white)
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 18)
        .padding(.bottom, 20)
        .frame(height: 180)
        .frame(maxWidth: .infinity)
        .background {
            TransparentBlurView(removeAllFilters: true)
                .blur(radius: 5, opaque: true)
                .background(.white.opacity(0.15))
        }
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.radius20))
    }
}

// MARK: 투평도 조절

struct TransparentBlurView: UIViewRepresentable {
    var removeAllFilters: Bool = false
    func makeUIView(context _: Context) -> UIVisualEffectView {
        let view = UIVisualEffectView(effect: UIBlurEffect(style: .systemUltraThinMaterial))
        view.overrideUserInterfaceStyle = .light
        return view
    }
    
    func updateUIView(_ uiView: UIVisualEffectView, context _: Context) {
        DispatchQueue.main.async {
            if let backdropLayer = uiView.layer.sublayers?.first {
                if removeAllFilters {
                    backdropLayer.filters = []
                } else {
                    backdropLayer.filters?.removeAll(where: { filter in
                        String(describing: filter) != "gaussianBlur"
                    })
                }
            }
        }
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
