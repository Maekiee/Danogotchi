import ComposableArchitecture
import DesignSystem
import SwiftUI

/// 달력의 하루 칸, 이웃 달과 미래 날짜는 누를 수 없음
struct CalendarMonthDayCell: View {
    enum Kind {
        case adjacent
        case future
        case selectable
    }

    let store: StoreOf<CalendarFeature>
    let date: Date
    let dayNumber: Int
    let label: String
    let kind: Kind
    let level: Int
    let wordCount: Int?
    let isToday: Bool

    private var color: Color {
        switch kind {
        case .adjacent: AppColor.gray45.opacity(0.5)
        case .future: AppColor.textSecondary.opacity(0.4)
        case .selectable:
            switch level {
            case 0: AppColor.textSecondary
            case 4: AppColor.white
            default: AppColor.textPrimary
            }
        }
    }

    var body: some View {
        let isSelected = kind != .adjacent && store.selectedDate == date
        let content = VStack(spacing: AppSpacing.space2) {
            Text("\(dayNumber)")
                .font(isSelected ? AppFont.bodyEmphasis : AppFont.body)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            Circle().fill(isSelected ? color : .clear).frame(width: 4, height: 4)
        }
        .foregroundStyle(color)
        .frame(maxWidth: .infinity, minHeight: 44)
        .background(level == 0 ? .clear : CalendarStyle.levelColor(level),
                    in: RoundedRectangle(cornerRadius: AppRadius.radius8))
        .overlay {
            if isToday {
                RoundedRectangle(cornerRadius: AppRadius.radius8)
                    .strokeBorder(AppColor.grass, lineWidth: AppBorder.regular)
            }
        }
        switch kind {
        case .adjacent:
            content.accessibilityHidden(true)
        case .future:
            content.accessibilityElement(children: .ignore).accessibilityLabel(label)
        case .selectable:
            Button { store.send(.dateTapped(date)) } label: {
                content.contentShape(Rectangle().inset(by: -AppSpacing.space2))
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(wordCount.map { String(localized: "\(label), 학습 단어 \($0)개") }
                ?? String(localized: "\(label), 학습 안 함"))
            .accessibilityValue(isToday ? String(localized: "오늘") : "")
            .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        }
    }
}
