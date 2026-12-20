import SwiftUI

struct StudyStatsWordDetailView: View {
    let word: VocabStats

    var body: some View {
        ScrollView {
            WordAccuracyCard(
                partTitle: StudyStatsStyle.partTitle(word.snapshot.partOfSpeechSnapshot),
                countText: "정답 \(word.correct) / \(word.total)회",
                word: word.snapshot.wordSnapshot,
                meaning: word.snapshot.meaningSnapshot,
                percent: word.accuracyPercent
            )
            .accessibilityIdentifier("studyStats.detailCard")
            .padding(AppSpacing.space20)
        }
        .font(AppFont.body)
        .foregroundStyle(AppColor.textPrimary)
        .background(AppColor.background.ignoresSafeArea())
        .accessibilityIdentifier("studyStats.wordDetail")
        .onAppear { CrashReporter.screenDidAppear("StudyStatsWordDetailView") }
    }
}
