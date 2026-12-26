import Charts
import DesignSystem
import Domain
import SwiftUI

/// 주제·품사 비율 도넛 차트 UI
struct StudyStatsDonutChart: View {
    let categories: [StudyStats.Category]
    let kind: StudyStatsCategoryKind
    let selected: String?
    let onSelect: (String) -> Void
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var selectedAngle: Double?

    var body: some View {
        let total = categories.reduce(0) { $0 + $1.total }
        let column = GridItem(.flexible(), spacing: AppSpacing.space20)
        VStack(spacing: AppSpacing.space12) {
            Chart(Array(categories.enumerated()).filter { $0.element.total > 0 }, id: \.element.id) { index, category in
                let value = "\(count(category.total)), \(StudyStatsStyle.percent(category.total, total))"
                SectorMark(angle: .value("값", category.total), innerRadius: .ratio(0.68), angularInset: 2)
                    .foregroundStyle(color(index, category.id))
                    .opacity(selected == nil || selected == category.id ? 1 : 0.45)
                    .accessibilityLabel(title(category.id))
                    .accessibilityValue(value)
            }
            .chartAngleSelection(value: $selectedAngle)
            .chartBackground { _ in
                VStack(spacing: AppSpacing.space2) {
                    Text("\(total)").font(AppFont.title2)
                    Text(kind == .topic ? String(localized: "회 풀이") : String(localized: "고유 단어"))
                        .font(AppFont.caption)
                }.accessibilityHidden(true)
            }
            .frame(width: 126, height: 126)
            LazyVGrid(columns: dynamicTypeSize.isAccessibilitySize ? [column] : [column, column], spacing: 0) {
                ForEach(Array(categories.enumerated()), id: \.element.id) { index, category in
                    let percent = StudyStatsStyle.percent(category.total, total)
                    let label = "\(title(category.id)), \(count(category.total)) · \(percent)"
                    Button { onSelect(category.id) } label: {
                        HStack(spacing: AppSpacing.space8) {
                            HStack(spacing: AppSpacing.space4) {
                                Circle().fill(color(index, category.id)).frame(width: 8, height: 8)
                                Text(title(category.id))
                            }
                            Spacer(minLength: 0)
                            Text("\(category.total)")
                            Text(percent)
                        }
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .font(AppFont.label)
                        .fontWeight(selected == category.id ? .bold : .regular)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(label)
                    .accessibilityIdentifier("studyStats.\(kind == .topic ? "topics" : "parts").\(category.id)")
                    .accessibilityAddTraits(selected == category.id ? .isSelected : [])
                }
            }
        }
        .onChange(of: selectedAngle) { _, angle in
            guard let angle, let id = categoryID(at: angle), id != selected else { return }
            onSelect(id)
        }
        if let category = categories.first(where: { $0.id == selected }) {
            let percent = StudyStatsStyle.percent(category.total, total)
            InfoBox(text: String(localized: "\(title(category.id)) · \(count(category.total)) · 전체의 \(percent)"))
        }
    }

    /// 차트에서 누른 누적 값이 속한 항목
    private func categoryID(at angle: Double) -> String? {
        var upperBound = 0
        for category in categories where category.total > 0 {
            upperBound += category.total
            if angle < Double(upperBound) { return category.id }
        }
        return categories.last { $0.total > 0 }?.id
    }

    /// 주제는 풀이 횟수, 품사는 고유 단어 수
    private func count(_ value: Int) -> String {
        kind == .topic ? String(localized: "\(value)회") : String(localized: "\(value)개")
    }

    private func title(_ id: String) -> String {
        kind == .topic ? BookTopic.title(id) : PartOfSpeech.title(id)
    }

    private func color(_ index: Int, _ id: String) -> Color {
        kind == .topic ? (BookTopic(rawValue: id)?.color ?? AppColor.gray45) : StudyStatsStyle.color(index)
    }
}
