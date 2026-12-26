import ComposableArchitecture
import DesignSystem
import Domain
import SwiftUI

struct StudyStatsView: View {
    let store: StoreOf<StudyStatsFeature>

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: AppSpacing.space16) {
                if let stats = store.stats, stats.totalAnswers > 0 {
                    VStack(alignment: .trailing, spacing: AppSpacing.space8) {
                        Button { store.send(.wordsButtonTapped) } label: {
                            Text("더보기 >")
                                .font(AppFont.label)
                                .foregroundStyle(AppColor.textSecondary)
                                .contentShape(Rectangle().inset(by: -14))
                        }
                        .buttonStyle(.plain)
                        .disabled(store.loadStatus == .failed)
                        .accessibilityLabel("누적 학습 단어 더보기")
                        SectionContainer {
                            AdaptiveStack(
                                horizontal: HStackLayout(alignment: .top, spacing: AppSpacing.space16),
                                vertical: VStackLayout(alignment: .leading, spacing: AppSpacing.space20)
                            ) {
                                StudyStatsSummary(
                                    title: String(localized: "누적 학습 단어"),
                                    value: String(localized: "\(stats.words.count)개")
                                )
                                StudyStatsSummary(
                                    title: String(localized: "총 정답률"),
                                    value: "\(stats.accuracyPercent)%"
                                )
                            }
                        }
                    }
                }

                switch store.loadStatus {
                case .loading where store.stats == nil:
                    VStack(spacing: AppSpacing.space16) {
                        ProgressView("학습 기록을 불러오고 있어요.").padding()
                        ForEach(0..<3) { _ in
                            RoundedRectangle(cornerRadius: AppRadius.radius16)
                                .fill(AppColor.gray45.opacity(0.12)).frame(height: 150)
                                .accessibilityHidden(true)
                        }
                    }.frame(maxWidth: .infinity)

                case .failed:
                    LoadFailureCard { store.send(.refresh) }

                case .idle, .loading:
                    if let stats = store.stats {
                        if stats.totalAnswers == 0 {
                            SectionContainer {
                                Image(systemName: "book.closed").font(.largeTitle).foregroundStyle(AppColor.primary)
                                    .accessibilityHidden(true)
                                SectionHeading(
                                    title: String(localized: "첫 학습을 기다리고 있어요"),
                                    subtitle: String(localized: "퀴즈에서 답변을 저장하면 학습량과 정답률을 확인할 수 있어요.")
                                )
                            }
                        } else {
                            StudyStatsChartSection(title: String(localized: "주제별 학습 비중")) {
                                StudyStatsDonutChart(categories: stats.topics, kind: .topic, selected: store.selectedTopic) {
                                    store.send(.topicSelected($0))
                                }
                            }
                            StudyStatsChartSection(title: String(localized: "학습 단어의 품사")) {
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
        .font(AppFont.body)
        .navigationTitle("학습 통계")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("학습 통계 닫기", systemImage: "xmark") { store.send(.closeButtonTapped) }
            }
        }
        .onAppear { store.send(.appeared) }
        .onDateChange { store.send(.refresh) }
    }
}
