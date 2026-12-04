import ComposableArchitecture
import SwiftUI

struct StudyStatsView: View {
    let store: StoreOf<StudyStatsFeature>
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: AppSpacing.space16) {
                if let stats = store.stats, stats.totalAnswers > 0 {
                    VStack(alignment: .trailing, spacing: AppSpacing.space8) {
                        Button { store.send(.wordsTapped) } label: {
                            Text("더보기 >")
                                .font(StudyStatsStyle.font(AppFont.label, relativeTo: .subheadline))
                                .foregroundStyle(Color(AppColor.textSecondary))
                                // 글자 크기는 그대로, 누르는 영역만 44pt로 확대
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
                                summary("누적 학습 단어", value: String(localized: "\(stats.words.count)개"))
                                summary("총 정답률", value: StudyStatsStyle.percent(stats.totalCorrect, stats.totalAnswers))
                            }
                        }
                    }
                }

                switch store.loadStatus {
                // 첫 진입만 스켈레톤, 이후 로딩은 이전 통계 유지
                case .loading where store.stats == nil:
                    VStack(spacing: AppSpacing.space16) {
                        ProgressView("학습 기록을 불러오고 있어요.").padding()
                        ForEach(0..<3) { _ in
                            RoundedRectangle(cornerRadius: AppRadius.radius16)
                                .fill(Color(AppColor.gray45).opacity(0.12)).frame(height: 150)
                                .accessibilityHidden(true)
                        }
                    }.frame(maxWidth: .infinity)
                case .failed:
                    StudyStatsCard {
                        Image(systemName: "exclamationmark.circle").font(.largeTitle)
                        StudyStatsHeading(
                            title: String(localized: "기록을 불러오지 못했어요"),
                            subtitle: String(localized: "잠시 후 다시 시도해 주세요. 저장된 학습 기록은 그대로 남아 있어요.")
                        )
                        Button("다시 시도") { store.send(.refresh) }
                            .buttonStyle(.borderedProminent).tint(Color(AppColor.primary))
                            .frame(minHeight: 44)
                    }
                case .idle, .loading:
                    if let stats = store.stats {
                        if stats.totalAnswers == 0 {
                            StudyStatsCard {
                                Image(systemName: "book.closed").font(.largeTitle).foregroundStyle(Color(AppColor.primary))
                                StudyStatsHeading(
                                    title: String(localized: "첫 학습을 기다리고 있어요"),
                                    subtitle: String(localized: "퀴즈에서 답변을 저장하면 학습량과 정답률을 확인할 수 있어요.")
                                )
                            }
                        } else {
                            chartSection("주제별 학습 비중") {
                                StudyStatsDonutChart(categories: stats.topics, kind: .topic, selected: store.selectedTopic) {
                                    store.send(.topicSelected($0))
                                }
                            }
                            chartSection("학습 단어의 품사") {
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
        .background(Color(AppColor.background).ignoresSafeArea())
        .foregroundStyle(Color(AppColor.textPrimary))
        .font(StudyStatsStyle.font(AppFont.body))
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
        .onDisappear { store.send(.disappeared) }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { store.send(.refresh) }
        }
        // 날짜·시간대 변경 알림은 백그라운드 스레드에서 올 수 있어 메인에서 받는다
        .onReceive(
            NotificationCenter.default.publisher(for: .NSCalendarDayChanged)
                .merge(with: NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange))
                .receive(on: DispatchQueue.main)
        ) { _ in
            store.send(.refresh)
        }
    }

    private func summary(_ title: LocalizedStringKey, value: String) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.space8) {
            Text(title).font(StudyStatsStyle.font(AppFont.label, relativeTo: .subheadline))
            Text(value).font(StudyStatsStyle.font(AppFont.display, relativeTo: .largeTitle)).monospacedDigit()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    // 제목은 카드 밖 왼쪽 위
    private func chartSection(_ title: LocalizedStringKey, @ViewBuilder chart: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.space8) {
            Text(title)
                .font(StudyStatsStyle.font(AppFont.bodyEmphasis))
                .accessibilityAddTraits(.isHeader)
            StudyStatsCard(content: chart)
        }
        .padding(.top, AppSpacing.space8)
    }
}
