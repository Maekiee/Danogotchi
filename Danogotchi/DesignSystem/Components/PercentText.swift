import SwiftUI

/// 큰 숫자 뒤에 작은 %를 붙인 정답률
public struct PercentText: View {
    let percent: Int

    public init(percent: Int) {
        self.percent = percent
    }

    public var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 0) {
            Text(verbatim: "\(percent)")
                .font(AppFont.largeDisplay)
            Text(verbatim: "%")
                .font(AppFont.scaled(.bold, size: 14, relativeTo: .footnote))
        }
    }
}

#if DEBUG
    #Preview("PercentText") {
        PercentText(percent: 75)
            .foregroundStyle(AppColor.textPrimary)
            .padding(AppSpacing.space20)
            .background(AppColor.background)
    }
#endif
