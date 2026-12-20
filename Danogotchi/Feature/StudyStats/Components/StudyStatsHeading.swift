import SwiftUI

/// 카드 제목·부제 UI
struct StudyStatsHeading: View {
    let title: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.space4) {
            Text(title).font(AppFont.title3)
                .accessibilityAddTraits(.isHeader)
            Text(subtitle).font(AppFont.footnote)
                .foregroundStyle(AppColor.textSecondary)
        }
    }
}
