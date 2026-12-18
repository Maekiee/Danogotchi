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
                StudyStatsSortMenu(order: $order, part: $part)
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
                    .font(AppFont.scaled(.title3, relativeTo: .title3))
                    .multilineTextAlignment(.center)
                    .padding(AppSpacing.space20)
                    .allowsHitTesting(false)
            }
        }
        .font(AppFont.scaled(.body))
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
}
