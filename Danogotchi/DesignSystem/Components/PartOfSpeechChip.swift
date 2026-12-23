import SwiftUI

/// 파스텔 카드 위의 품사 표시
struct PartOfSpeechChip: View {
    let title: String

    var body: some View {
        Text(title)
            .font(AppFont.label)
            .foregroundStyle(AppColor.black)
            .padding(.horizontal, AppSpacing.space12)
            .frame(minHeight: 24)
            .overlay(Capsule().strokeBorder(AppColor.black, lineWidth: AppBorder.regular))
    }
}

#if DEBUG
    #Preview("PartOfSpeechChip") {
        PartOfSpeechChip(title: "명사")
            .padding(AppSpacing.space20)
            .background(AppColor.pastel(for: "journey"))
    }
#endif
