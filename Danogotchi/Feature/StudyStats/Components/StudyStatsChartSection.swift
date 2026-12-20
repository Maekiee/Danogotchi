import SwiftUI

/// 카드 밖 왼쪽 위에 제목이 있는 차트 영역
struct StudyStatsChartSection<Chart: View>: View {
    let title: LocalizedStringKey
    @ContentBuilder let chart: Chart

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.space8) {
            Text(title)
                .font(AppFont.scaled(.bodyEmphasis))
                .accessibilityAddTraits(.isHeader)
            SectionContainer { chart }
        }
        .padding(.top, AppSpacing.space8)
    }
}
