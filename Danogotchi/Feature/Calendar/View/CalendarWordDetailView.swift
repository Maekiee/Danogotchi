import SwiftUI

/// 캘린더 단어 상세 시트, 그날 풀이만 표시
struct CalendarWordDetailView: View {
    let word: VocabStats

    var body: some View {
        ScrollView {
            CalendarWordDetailCard(word: word)
                .accessibilityIdentifier("calendar.detailCard")
                .padding(AppSpacing.space20)
        }
        .font(AppFont.scaled(.body))
        .foregroundStyle(AppColor.textPrimary)
        .background(AppColor.background.ignoresSafeArea())
        .onAppear { CrashReporter.screenDidAppear("CalendarWordDetailView") }
    }
}
