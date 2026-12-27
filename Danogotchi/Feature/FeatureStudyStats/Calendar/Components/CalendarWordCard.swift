import DesignSystem
import Domain
import SwiftUI

/// 날짜별 단어 카드 UI (단어장 상세 카드 모양, 북마크 없음)
struct CalendarWordCard: View {
    let word: VocabStats

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            PartOfSpeechChip(title: PartOfSpeech.title(word.snapshot.partOfSpeechSnapshot))
            Spacer(minLength: AppSpacing.space8)
            HStack(alignment: .bottom, spacing: AppSpacing.space8) {
                VStack(alignment: .leading, spacing: AppSpacing.space6) {
                    Text(word.snapshot.wordSnapshot)
                        .font(AppFont.title1)
                        .lineLimit(2)
                    Text("\(word.snapshot.meaningSnapshot) · \(word.total)번 학습")
                        .font(AppFont.footnote)
                }
                Spacer(minLength: 0)
                PercentText(percent: word.accuracyPercent)
                    .monospacedDigit()
                    .fixedSize()
            }
        }
        .padding(.top, AppSpacing.space18)
        .padding(.horizontal, AppSpacing.space18)
        .padding(.bottom, AppSpacing.space20)
        .frame(maxWidth: .infinity, minHeight: 168, alignment: .leading)
        .foregroundStyle(AppColor.black)
        .background(AppColor.pastel(for: word.snapshot.wordSnapshot))
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.radius20))
    }
}
