#if DEBUG
    import ComposableArchitecture
    import Domain
    import DomainTesting
    import SwiftUI

    private struct StudyStatsPreview: View {
        enum Scenario {
            case normal, empty, loading, error
        }

        let scenario: Scenario

        var body: some View {
            let now = Date()
            let records = scenario == .empty ? StudyStatsRecords(histories: [], sessions: []) : .mock(now: now)
            let stats = StudyStats(records: records, now: now)
            NavigationStack {
                StudyStatsView(store: Store(initialState: state(stats)) {
                    StudyStatsFeature()
                } withDependencies: {
                    $0.studyStatsClient.fetch = { stats }
                })
            }
        }

        private func state(_ stats: StudyStats) -> StudyStatsFeature.State {
            switch scenario {
            case .normal, .empty: StudyStatsFeature.State(stats: stats)
            case .loading: StudyStatsFeature.State(loadStatus: .loading)
            case .error: StudyStatsFeature.State(stats: stats, loadStatus: .failed)
            }
        }
    }

    #Preview("학습 통계") { StudyStatsPreview(scenario: .normal) }
    #Preview("학습 기록 없음") { StudyStatsPreview(scenario: .empty) }
    #Preview("불러오는 중") { StudyStatsPreview(scenario: .loading) }
    #Preview("불러오기 실패") { StudyStatsPreview(scenario: .error) }
    #Preview("단어 상세 카드") { StudyStatsWordDetailView(word: .mock()) }
#endif
