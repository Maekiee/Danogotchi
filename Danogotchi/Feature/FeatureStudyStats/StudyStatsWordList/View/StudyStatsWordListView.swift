import ComposableArchitecture
import DesignSystem
import Domain
import SwiftUI
#if DEBUG
    import DomainTesting
#endif

struct StudyStatsWordListView: View {
    @Bindable var store: StoreOf<StudyStatsWordListFeature>

    var body: some View {
        let sortedWords = store.sortedWords
        ScrollView {
            LazyVStack(alignment: .trailing, spacing: AppSpacing.space16) {
                Menu {
                    Section("순서") {
                        ForEach([VocabStats.Order.highAccuracy, .lowAccuracy], id: \.self) { option in
                            Toggle(option.title, isOn: $store.order[isSelected: option])
                        }
                    }
                    Section("품사") {
                        ForEach([nil, .noun, .verb, .adj, .adv] as [PartOfSpeech?], id: \.self) { option in
                            Toggle(option.map(title) ?? String(localized: "전체 품사"), isOn: $store.part[isSelected: option])
                        }
                    }
                } label: {
                    HStack(spacing: AppSpacing.space8) {
                        Image(systemName: "arrow.up.arrow.down").accessibilityHidden(true)
                        Text([store.order.title, store.part.map(title)].compactMap(\.self).joined(separator: " · "))
                    }
                    .font(AppFont.label)
                    .foregroundStyle(AppColor.textPrimary)
                    .padding(.horizontal, AppSpacing.space16)
                    .frame(minHeight: 44)
                    .background(AppColor.card, in: Capsule())
                    .overlay(Capsule().strokeBorder(AppColor.textPrimary.opacity(0.15), lineWidth: AppBorder.thin))
                }
                .accessibilityIdentifier("studyStats.sort")
                ForEach(sortedWords) { word in
                    Button { store.send(.wordTapped(word)) } label: {
                        WordAccuracyCard(word: word, countText: String(localized: "정답 \(word.correct) / \(word.total)회"))
                    }
                    .buttonStyle(.plain)
                    .accessibilityElement(children: .combine)
                }
            }.padding(AppSpacing.space20)
        }
        .overlay {
            if let part = store.part, sortedWords.isEmpty {
                Text("아직 학습한 \(PartOfSpeech.title(part.rawValue))가 없습니다")
                    .font(AppFont.scaled(.title3, relativeTo: .title3))
                    .multilineTextAlignment(.center)
                    .padding(AppSpacing.space20)
                    .allowsHitTesting(false)
            }
        }
        .font(AppFont.body)
        .foregroundStyle(AppColor.textPrimary)
        .background(AppColor.background.ignoresSafeArea())
        .navigationTitle("학습한 단어")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("학습 통계 닫기", systemImage: "xmark") { store.send(.closeButtonTapped) }
            }
        }
    }

    private func title(_ part: PartOfSpeech) -> String {
        String(localized: "\(PartOfSpeech.title(part.rawValue))만")
    }
}

extension Equatable {
    /// 여러 값 중 하나를 고르는 Toggle용 바인딩 경로, 꺼도 선택은 그대로
    fileprivate subscript(isSelected option: Self) -> Bool {
        get { self == option }
        set { if newValue { self = option } }
    }
}

#if DEBUG
    #Preview("StudyStatsWordListView") {
        let now = Date()
        NavigationStack {
            StudyStatsWordListView(store: Store(
                initialState: StudyStatsWordListFeature.State(words: StudyStats(records: .mock(now: now), now: now).words)
            ) {
                StudyStatsWordListFeature()
            })
        }
    }
#endif
