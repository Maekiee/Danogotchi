import SwiftUI

/// 캘린더 단어 상세 시트, 그날 풀이만 표시
struct CalendarWordDetailView: View {
    let word: VocabStats

    var body: some View {
        ScrollView {
            WordAccuracyCard(
                partTitle: CalendarStyle.partTitle(word.snapshot.partOfSpeechSnapshot),
                countText: "이날 정답 \(word.correct) / \(word.total)회",
                word: word.snapshot.wordSnapshot,
                meaning: word.snapshot.meaningSnapshot,
                percent: word.accuracyPercent
            )
            .accessibilityIdentifier("calendar.detailCard")
            .padding(AppSpacing.space20)
        }
        .font(AppFont.body)
        .foregroundStyle(AppColor.textPrimary)
        .background(AppColor.background.ignoresSafeArea())
        .onAppear { CrashReporter.screenDidAppear("CalendarWordDetailView") }
    }
}
