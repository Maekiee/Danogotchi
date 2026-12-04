import SwiftUI

struct StudyStatsWordListView: View {
    let words: [VocabStats]
    let onSelect: (VocabStats) -> Void
    let onClose: () -> Void

    @State private var order = VocabStats.Order.lowAccuracy
    @State private var part: PartOfSpeech?

    var body: some View {
        let sortedWords = words.sorted(by: order, part: part)
        ScrollView {
            LazyVStack(alignment: .trailing, spacing: AppSpacing.space16) {
                sortMenu
                ForEach(sortedWords) { word in
                    Button { onSelect(word) } label: {
                        StudyStatsWordCard(word: word)
                    }
                    .buttonStyle(.plain)
                    .accessibilityElement(children: .combine)
                }
            }.padding(AppSpacing.space20)
        }
        .overlay {
            if let part, sortedWords.isEmpty {
                Text("아직 학습한 \(StudyStatsStyle.partTitle(part.rawValue))가 없습니다")
                    .font(StudyStatsStyle.font(AppFont.title3, relativeTo: .title3))
                    .multilineTextAlignment(.center)
                    .padding(AppSpacing.space20)
                    .allowsHitTesting(false)
            }
        }
        .font(StudyStatsStyle.font(AppFont.body))
        .foregroundStyle(Color(AppColor.textPrimary))
        .background(Color(AppColor.background).ignoresSafeArea())
        .navigationTitle("학습한 단어")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { CrashReporter.screenDidAppear("StudyStatsWordListView") }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(action: onClose) { Image(systemName: "xmark").frame(minWidth: 44, minHeight: 44) }
                    .accessibilityLabel("학습 통계 닫기")
            }
        }
    }

    private var sortMenu: some View {
        Menu {
            // Picker는 메뉴에서 Section 제목을 숨김
            Section("순서") {
                ForEach([VocabStats.Order.highAccuracy, .lowAccuracy], id: \.self) { option in
                    Toggle(title(option), isOn: Binding(get: { order == option }, set: { _ in order = option }))
                }
            }
            Section("품사") {
                ForEach([nil, .noun, .verb, .adj, .adv] as [PartOfSpeech?], id: \.self) { option in
                    Toggle(option.map(title) ?? String(localized: "전체 품사"),
                           isOn: Binding(get: { part == option }, set: { _ in part = option }))
                }
            }
        } label: {
            HStack(spacing: AppSpacing.space8) {
                Image(systemName: "arrow.up.arrow.down").accessibilityHidden(true)
                Text([title(order), part.map(title)].compactMap { $0 }.joined(separator: " · "))
            }
            .font(StudyStatsStyle.font(AppFont.label, relativeTo: .subheadline))
            .foregroundStyle(Color(AppColor.textPrimary))
            .padding(.horizontal, AppSpacing.space16)
            .frame(minHeight: 44)
            .background(Color(AppColor.card), in: Capsule())
            .overlay(Capsule().strokeBorder(Color(AppColor.textPrimary).opacity(0.15), lineWidth: AppBorder.thin))
        }
        .accessibilityIdentifier("studyStats.sort")
    }

    private func title(_ order: VocabStats.Order) -> String {
        switch order {
        case .highAccuracy: return String(localized: "정답률 높은순")
        case .lowAccuracy: return String(localized: "정답률 낮은순")
        }
    }

    private func title(_ part: PartOfSpeech) -> String {
        String(localized: "\(StudyStatsStyle.partTitle(part.rawValue))만")
    }
}
