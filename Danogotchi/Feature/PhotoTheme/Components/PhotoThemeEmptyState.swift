import SwiftUI

/// 사진을 고르기 전의 안내
struct PhotoThemeEmptyState: View {
    var body: some View {
        VStack(spacing: AppSpacing.space12) {
            Image(systemName: "photo.on.rectangle")
                .font(.system(size: 44))
                .foregroundColor(AppColor.gray45)
            Text("배경으로 쓸 사진을 골라주세요")
                .font(AppFont.body)
                .foregroundColor(AppColor.textSecondary)
                .centeredLinesWhenEnlarged()
        }
        .padding(.horizontal, AppSpacing.space20)
    }
}
