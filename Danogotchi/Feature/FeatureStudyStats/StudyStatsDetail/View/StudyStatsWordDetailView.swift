import DesignSystem
import Domain
import SwiftUI

struct StudyStatsWordDetailView: View {
    let word: VocabStats

    var body: some View {
        ScrollView {
            WordAccuracyCard(word: word, countText: String(localized: "정답 \(word.correct) / \(word.total)회"))
                .accessibilityIdentifier("studyStats.detailCard")
                .padding(AppSpacing.space20)
        }
        .font(AppFont.body)
        .foregroundStyle(AppColor.textPrimary)
        .background(AppColor.background.ignoresSafeArea())
        .accessibilityIdentifier("studyStats.wordDetail")
    }
}
