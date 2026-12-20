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
                Menu {
                    Section("순서") {
                        ForEach([VocabStats.Order.highAccuracy, .lowAccuracy], id: \.self) { option in
                            Toggle(title(option), isOn: $order[isSelected: option])
                        }
                    }
                    Section("품사") {
                        ForEach([nil, .noun, .verb, .adj, .adv] as [PartOfSpeech?], id: \.self) { option in
                            Toggle(option.map(title) ?? String(localized: "전체 품사"), isOn: $part[isSelected: option])
                        }
                    }
                } label: {
                    HStack(spacing: AppSpacing.space8) {
                        Image(systemName: "arrow.up.arrow.down").accessibilityHidden(true)
                        Text([title(order), part.map(title)].compactMap(\.self).joined(separator: " · "))
                    }
                    .font(AppFont.label)
                    .foregroundStyle(AppColor.textPrimary)
                    .padding(.horizontal, AppSpacing.space16)
                    .frame(minHeight: 44)
                    .background(AppColor.card, in: Capsule())
                    .overlay(Capsule().strokeBorder(AppColor.textPrimary.opacity(0.15), lineWidth: AppBorder.thin))
                }
                .accessibilityIdentifier("studyStats.sort")
                ForEach(sortedWords) { word in
                    Button { onSelect(word) } label: {
                        WordAccuracyCard(
                            partTitle: StudyStatsStyle.partTitle(word.snapshot.partOfSpeechSnapshot),
                            countText: "정답 \(word.correct) / \(word.total)회",
                            word: word.snapshot.wordSnapshot,
                            meaning: word.snapshot.meaningSnapshot,
                            percent: word.accuracyPercent
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityElement(children: .combine)
                }
            }.padding(AppSpacing.space20)
        }
        .overlay {
            if let part, sortedWords.isEmpty {
                Text("아직 학습한 \(StudyStatsStyle.partTitle(part.rawValue))가 없습니다")
                    .font(AppFont.scaled(.title3, relativeTo: .title3))
                    .multilineTextAlignment(.center)
                    .padding(AppSpacing.space20)
                    .allowsHitTesting(false)
            }
        }
        .font(AppFont.body)
        .foregroundStyle(AppColor.textPrimary)
        .background(AppColor.background.ignoresSafeArea())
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

extension Equatable {
    /// 여러 값 중 하나를 고르는 Toggle용 바인딩 경로, 꺼도 선택은 그대로
    fileprivate subscript(isSelected option: Self) -> Bool {
        get { self == option }
        set { if newValue { self = option } }
    }
}
