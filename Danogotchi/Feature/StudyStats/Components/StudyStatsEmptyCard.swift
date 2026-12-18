import SwiftUI

/// 풀이 기록이 없을 때의 안내 카드
struct StudyStatsEmptyCard: View {
    var body: some View {
        StudyStatsCard {
            Image(systemName: "book.closed").font(.largeTitle).foregroundStyle(AppColor.primary)
            StudyStatsHeading(
                title: String(localized: "첫 학습을 기다리고 있어요"),
                subtitle: String(localized: "퀴즈에서 답변을 저장하면 학습량과 정답률을 확인할 수 있어요.")
            )
        }
    }
}
