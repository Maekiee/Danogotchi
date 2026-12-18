import SwiftUI

/// 카드 가운데의 단어와 뜻
struct CardBlurWords: View {
    let title: String
    let subtitle: String
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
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
}
