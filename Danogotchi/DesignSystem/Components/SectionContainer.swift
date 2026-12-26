import SwiftUI

/// 섹션 내용을 카드 배경과 둥근 모서리로 감싸는 컨테이너
public struct SectionContainer<Content: View>: View {
    let content: Content

    public init(@ContentBuilder content: () -> Content) {
        self.content = content()
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.space16) { content }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(AppSpacing.space20)
            .background(AppColor.card)
            .clipShape(RoundedRectangle(cornerRadius: AppRadius.radius16))
    }
}

#if DEBUG
    #Preview("SectionContainer") {
        SectionContainer {
            Text("제목")
                .font(AppFont.title3)
            Text("내용")
                .font(AppFont.body)
        }
        .foregroundStyle(AppColor.textPrimary)
        .padding(AppSpacing.space20)
        .background(AppColor.background)
    }
#endif
