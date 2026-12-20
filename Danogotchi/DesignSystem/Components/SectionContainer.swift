import SwiftUI

/// 섹션 내용을 카드 배경과 둥근 모서리로 감싸는 컨테이너
struct SectionContainer<Content: View>: View {
    @ContentBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.space16) { content }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(AppSpacing.space20)
            .background(AppColor.card)
            .clipShape(RoundedRectangle(cornerRadius: AppRadius.radius16))
    }
}
