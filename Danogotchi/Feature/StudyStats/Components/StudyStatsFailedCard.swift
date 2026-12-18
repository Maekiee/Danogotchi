import ComposableArchitecture
import SwiftUI

/// 읽기 실패 안내와 다시 시도 버튼
struct StudyStatsFailedCard: View {
    let store: StoreOf<StudyStatsFeature>

    var body: some View {
        StudyStatsCard {
            Image(systemName: "exclamationmark.circle").font(.largeTitle)
            StudyStatsHeading(
                title: String(localized: "기록을 불러오지 못했어요"),
                subtitle: String(localized: "잠시 후 다시 시도해 주세요. 저장된 학습 기록은 그대로 남아 있어요.")
            )
            Button("다시 시도") { store.send(.refresh) }
                .buttonStyle(.borderedProminent).tint(AppColor.primary)
                .frame(minHeight: 44)
        }
    }
}
