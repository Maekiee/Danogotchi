import DesignSystem
import SwiftUI

/// 제목과 큰 숫자 한 쌍
struct StudyStatsSummary: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.space8) {
            Text(title).font(AppFont.label)
            Text(value).font(AppFont.display).monospacedDigit()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}
