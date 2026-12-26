import DesignSystem
import SwiftUI

/// 로딩·빈 상태 UI
struct CalendarStateCard: View {
    enum Kind { case loading, empty }

    let kind: Kind

    var body: some View {
        switch kind {
        case .loading:
            VStack(spacing: AppSpacing.space16) {
                ProgressView("학습 기록을 불러오고 있어요.").padding()
                ForEach([158, 440], id: \.self) { height in
                    RoundedRectangle(cornerRadius: AppRadius.radius16)
                        .fill(AppColor.gray45.opacity(0.12)).frame(height: CGFloat(height))
                        .accessibilityHidden(true)
                }
            }
            .frame(maxWidth: .infinity)

        case .empty:
            SectionContainer {
                Image(systemName: "book.closed").font(.largeTitle).foregroundStyle(AppColor.primary)
                    .accessibilityHidden(true)
                SectionHeading(title: String(localized: "학습을 시작하면 잔디와 달력이 채워져요"))
            }
        }
    }
}
