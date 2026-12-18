import ComposableArchitecture
import SwiftUI

struct StudyStatsView: View {
    let store: StoreOf<StudyStatsFeature>
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: AppSpacing.space16) {
                if let stats = store.stats, stats.totalAnswers > 0 {
                    StudyStatsTotals(
                        store: store,
                        wordCount: stats.words.count,
                        totalCorrect: stats.totalCorrect,
                        totalAnswers: stats.totalAnswers
                    )
                }

                switch store.loadStatus {
                case .loading where store.stats == nil:
                    StudyStatsLoadingPlaceholder()
                case .failed:
                    StudyStatsFailedCard(store: store)
                case .idle, .loading:
                    if let stats = store.stats {
                        if stats.totalAnswers == 0 {
                            StudyStatsEmptyCard()
                        } else {
                            StudyStatsChartSection(title: "주제별 학습 비중") {
                                StudyStatsDonutChart(categories: stats.topics, kind: .topic, selected: store.selectedTopic) {
                                    store.send(.topicSelected($0))
                                }
                            }
                            StudyStatsChartSection(title: "학습 단어의 품사") {
                                StudyStatsDonutChart(categories: stats.parts, kind: .partOfSpeech, selected: store.selectedPart) {
                                    store.send(.partSelected($0))
                                }
                            }
                        }
                    }
                }
            }
            .padding(AppSpacing.space20)
        }
        .background(AppColor.background.ignoresSafeArea())
        .foregroundStyle(AppColor.textPrimary)
        .font(AppFont.scaled(.body))
        .navigationTitle("학습 통계")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { store.send(.closeButtonTapped) } label: {
                    Image(systemName: "xmark").frame(minWidth: 40, minHeight: 40)
                }
                .accessibilityLabel("학습 통계 닫기")
            }
        }
        .task { store.send(.appeared) }
        .onAppear { CrashReporter.screenDidAppear("StudyStatsView") }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { store.send(.refresh) }
        }
        .onReceive(
            NotificationCenter.default.publisher(for: .NSCalendarDayChanged)
                .merge(with: NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange))
                .receive(on: DispatchQueue.main)
        ) { _ in
            store.send(.refresh)
        }
    }
}
