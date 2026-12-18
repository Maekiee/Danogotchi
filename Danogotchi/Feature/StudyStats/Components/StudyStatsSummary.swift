import SwiftUI

/// 제목과 큰 숫자 한 쌍
struct StudyStatsSummary: View {
    let title: LocalizedStringKey
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.space8) {
            Text(title).font(AppFont.scaled(.label, relativeTo: .subheadline))
            Text(value).font(AppFont.scaled(.display, relativeTo: .largeTitle)).monospacedDigit()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}
