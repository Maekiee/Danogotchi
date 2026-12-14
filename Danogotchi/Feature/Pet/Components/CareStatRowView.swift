import SwiftUI

/// 돌봄 수치 이름·게이지·값 한 줄 UI
struct CareStatRowView: View {
    let stat: PetCareStat
    let value: Double

    var body: some View {
        let isDanger = value <= PetState.dangerThreshold
        let displayValue = Int(value.rounded())

        HStack(spacing: AppSpacing.space8) {
            Text(stat.title)
                .font(AppFont.label)
                .foregroundStyle(AppColor.textPrimary)
                .frame(width: 52, alignment: .leading)
            CustomProgressView(progress: value / PetState.maxStat, fillColor: stat.color)
                .frame(height: 12)
            Text(verbatim: "\(displayValue)")
                .font(AppFont.footnote)
                .foregroundStyle(isDanger ? AppColor.error : AppColor.textSecondary)
                .frame(width: 32, alignment: .trailing)
        }
        .frame(height: 20)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(stat.title)
        .accessibilityValue(isDanger ? String(localized: "\(displayValue)퍼센트, 위험") : String(localized: "\(displayValue)퍼센트"))
        .accessibilityIdentifier("pet.stat.\(stat.rawValue)")
    }
}

#if DEBUG
    #Preview("CareStatRowView") {
        VStack(spacing: AppSpacing.space12) {
            CareStatRowView(stat: .satiety, value: 70)
            CareStatRowView(stat: .hydration, value: 15)
        }
        .padding(AppSpacing.space20)
        .background(AppColor.background)
    }
#endif
