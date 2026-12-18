import SwiftUI

/// 카드 위쪽의 저장·발음 버튼
struct CardBlurControls: View {
    let title: String
    let isSpeaking: Bool
    let isSaved: Bool
    let showsSaveButton: Bool
    let onSpeakerTap: (() -> Void)?
    let onSaveTap: (() -> Void)?

    var body: some View {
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
}
