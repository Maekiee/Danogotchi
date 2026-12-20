import SwiftUI

/// 날짜별 단어 카드 UI (단어장 상세 카드 모양, 북마크 없음)
struct CalendarWordCard: View {
    let word: VocabStats

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(CalendarStyle.partTitle(word.snapshot.partOfSpeechSnapshot))
                .font(AppFont.label)
                .padding(.horizontal, AppSpacing.space12)
                .frame(minHeight: 24)
                .overlay(Capsule().strokeBorder(AppColor.black, lineWidth: AppBorder.regular))
            Spacer(minLength: AppSpacing.space8)
            HStack(alignment: .bottom, spacing: AppSpacing.space8) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(word.snapshot.wordSnapshot)
                        .font(AppFont.title1)
                        .lineLimit(2)
                    Text("\(word.snapshot.meaningSnapshot) · \(word.total)번 학습")
                        .font(AppFont.footnote)
                }
                Spacer(minLength: 0)
                (Text("\(word.accuracyPercent)")
                    .font(AppFont.largeDisplay)
                    + Text(verbatim: "%").font(AppFont.scaled(.bold, size: 14, relativeTo: .footnote)))
                    .monospacedDigit()
                    .fixedSize()
            }
        }
        .padding(.top, 18)
        .padding(.horizontal, 18)
        .padding(.bottom, AppSpacing.space20)
        .frame(maxWidth: .infinity, minHeight: 168, alignment: .leading)
        .foregroundStyle(AppColor.black)
        .background(AppColor.pastel(for: word.snapshot.wordSnapshot))
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.radius20))
    }
}
