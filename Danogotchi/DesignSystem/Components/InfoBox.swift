import SwiftUI

/// 옅은 배경의 안내 문구 상자
public struct InfoBox: View {
    let text: String

    public init(text: String) {
        self.text = text
    }

    public var body: some View {
        Text(text)
            .font(AppFont.footnote)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(AppSpacing.space12)
            .background(AppColor.gray45.opacity(0.12), in: RoundedRectangle(cornerRadius: AppRadius.radius8))
    }
}

#if DEBUG
    #Preview("InfoBox") {
        InfoBox(text: "이날은 학습 기록이 없어요")
            .foregroundStyle(AppColor.textPrimary)
            .padding(AppSpacing.space20)
            .background(AppColor.background)
    }
#endif
