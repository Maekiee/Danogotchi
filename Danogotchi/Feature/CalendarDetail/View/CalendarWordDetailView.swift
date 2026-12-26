import DesignSystem
import Domain
import SwiftUI
#if DEBUG
    import DomainTesting
#endif

/// 캘린더 단어 상세 시트, 그날 풀이만 표시
struct CalendarWordDetailView: View {
    let word: VocabStats

    var body: some View {
        ScrollView {
            WordAccuracyCard(word: word, countText: String(localized: "이날 정답 \(word.correct) / \(word.total)회"))
                .accessibilityIdentifier("calendar.detailCard")
                .padding(AppSpacing.space20)
        }
        .font(AppFont.body)
        .foregroundStyle(AppColor.textPrimary)
        .background(AppColor.background.ignoresSafeArea())
    }
}

#if DEBUG
    #Preview("CalendarWordDetailView") {
        CalendarWordDetailView(word: .mock())
    }
#endif
