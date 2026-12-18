import SwiftUI

/// 제목이 붙은 휠 피커
struct CalendarWheelPicker: View {
    let title: String
    @Binding var selection: Int
    let values: [Int]
    let label: (Int) -> String

    var body: some View {
        VStack(spacing: AppSpacing.space4) {
            Text(title)
                .font(AppFont.scaled(.footnote, relativeTo: .footnote))
                .foregroundStyle(AppColor.textSecondary)
            Picker(title, selection: $selection) {
                ForEach(values, id: \.self) { Text(verbatim: label($0)).tag($0) }
            }
            .pickerStyle(.wheel)
        }
        .frame(maxWidth: .infinity)
    }
}
