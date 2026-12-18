import SwiftUI

/// 정답률 순서와 품사 필터를 고르는 메뉴, 라벨에 현재 선택을 보인다
struct StudyStatsSortMenu: View {
    @Binding var order: VocabStats.Order
    @Binding var part: PartOfSpeech?

    var body: some View {
        Menu {
            Section("순서") {
                Picker("순서", selection: $order) {
                    ForEach([VocabStats.Order.highAccuracy, .lowAccuracy], id: \.self) { option in
                        Text(title(option)).tag(option)
                    }
                }
                .pickerStyle(.inline)
                .labelsHidden()
            }
            Section("품사") {
                Picker("품사", selection: $part) {
                    ForEach([nil, .noun, .verb, .adj, .adv] as [PartOfSpeech?], id: \.self) { option in
                        Text(option.map(title) ?? String(localized: "전체 품사")).tag(option)
                    }
                }
                .pickerStyle(.inline)
                .labelsHidden()
            }
        } label: {
            HStack(spacing: AppSpacing.space8) {
                Image(systemName: "arrow.up.arrow.down").accessibilityHidden(true)
                Text([title(order), part.map(title)].compactMap(\.self).joined(separator: " · "))
            }
            .font(AppFont.scaled(.label, relativeTo: .subheadline))
            .foregroundStyle(AppColor.textPrimary)
            .padding(.horizontal, AppSpacing.space16)
            .frame(minHeight: 44)
            .background(AppColor.card, in: Capsule())
            .overlay(Capsule().strokeBorder(AppColor.textPrimary.opacity(0.15), lineWidth: AppBorder.thin))
        }
        .accessibilityIdentifier("studyStats.sort")
    }

    private func title(_ order: VocabStats.Order) -> String {
        switch order {
        case .highAccuracy: String(localized: "정답률 높은순")
        case .lowAccuracy: String(localized: "정답률 낮은순")
        }
    }

    private func title(_ part: PartOfSpeech) -> String {
        String(localized: "\(StudyStatsStyle.partTitle(part.rawValue))만")
    }
}
