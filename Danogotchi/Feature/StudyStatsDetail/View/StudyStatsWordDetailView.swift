import SwiftUI

struct StudyStatsWordDetailView: View {
    let word: VocabStats

    var body: some View {
        ScrollView {
            StudyStatsWordCard(word: word)
                .accessibilityIdentifier("studyStats.detailCard")
                .padding(AppSpacing.space20)
        }
        .font(AppFont.scaled(.body))
        .foregroundStyle(AppColor.textPrimary)
        .background(AppColor.background.ignoresSafeArea())
        .accessibilityIdentifier("studyStats.wordDetail")
        .onAppear { CrashReporter.screenDidAppear("StudyStatsWordDetailView") }
    }
}
