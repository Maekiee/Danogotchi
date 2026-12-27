import DesignSystem
import Domain
import SwiftUI

/// 돌봄 수치 이름·게이지·값 한 줄 UI
struct CareStatRowView: View {
    let stat: PetCareStat
    let value: Double
    let isInDanger: Bool

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .subheadline) private var titleWidth = 52
    @ScaledMetric(relativeTo: .footnote) private var valueWidth = 32

    var body: some View {
        let displayValue = Int(value.rounded())

        let title = Text(stat.title)
            .font(AppFont.label)
            .foregroundStyle(AppColor.textPrimary)
        let gauge = CustomProgressView(progress: value / PetState.maxStat, fillColor: stat.color)
            .frame(height: 12)
        let number = Text(verbatim: "\(displayValue)")
            .font(AppFont.footnote)
            .foregroundStyle(isInDanger ? AppColor.error : AppColor.textSecondary)

        Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(spacing: AppSpacing.space4) {
                    HStack {
                        title
                        Spacer()
                        number
                    }
                    gauge
                }
            } else {
                HStack(spacing: AppSpacing.space8) {
                    title.frame(width: titleWidth, alignment: .leading)
                    gauge
                    number.frame(width: valueWidth, alignment: .trailing)
                }
                .frame(minHeight: 20)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(stat.title)
        .accessibilityValue(isInDanger ? String(localized: "\(displayValue)퍼센트, 위험") : String(localized: "\(displayValue)퍼센트"))
        .accessibilityIdentifier("pet.stat.\(stat.rawValue)")
    }
}

#if DEBUG
    #Preview("CareStatRowView") {
        VStack(spacing: AppSpacing.space12) {
            CareStatRowView(stat: .satiety, value: 70, isInDanger: false)
            CareStatRowView(stat: .hydration, value: 15, isInDanger: true)
        }
        .padding(AppSpacing.space20)
        .background(AppColor.background)
    }
#endif
