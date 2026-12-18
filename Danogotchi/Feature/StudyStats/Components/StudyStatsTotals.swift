import ComposableArchitecture
import SwiftUI

/// 누적 학습 단어 수와 총 정답률, 위에 단어 목록으로 가는 더보기
struct StudyStatsTotals: View {
    let store: StoreOf<StudyStatsFeature>
    let wordCount: Int
    let totalCorrect: Int
    let totalAnswers: Int
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .trailing, spacing: AppSpacing.space8) {
            Button { store.send(.wordsTapped) } label: {
                Text("더보기 >")
                    .font(AppFont.scaled(.label, relativeTo: .subheadline))
                    .foregroundStyle(AppColor.textSecondary)
                    .contentShape(Rectangle().inset(by: -14))
            }
            .buttonStyle(.plain)
            .disabled(store.loadStatus == .failed)
            .accessibilityLabel("누적 학습 단어 더보기")
            StudyStatsCard {
                let layout = dynamicTypeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: AppSpacing.space20))
                    : AnyLayout(HStackLayout(alignment: .top, spacing: AppSpacing.space16))
                layout {
                    StudyStatsSummary(title: "누적 학습 단어", value: String(localized: "\(wordCount)개"))
                    StudyStatsSummary(title: "총 정답률", value: StudyStatsStyle.percent(totalCorrect, totalAnswers))
                }
            }
        }
    }
}
