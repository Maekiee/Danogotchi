import ComposableArchitecture
import DesignSystem
import Domain
import SwiftUI
#if DEBUG
    import DomainTesting
#endif

struct VocabBookDetailView: View {
    @Bindable var store: StoreOf<VocabBookDetailFeature>

    var body: some View {
        let menu = $store.scope(\.$menu, action: \.menu)
        ScrollView {
            LazyVStack(spacing: AppSpacing.space16) {
                ForEach(store.words, id: \.word.id) { item in
                    VocabBookDetailCard(
                        item: item, isMyBook: store.isMyBook,
                        onMore: { store.send(.moreButtonTapped(item.word)) },
                        onSave: { store.send(.saveButtonTapped(item.word)) }
                    )
                    .confirmationDialog(store.menuVocabID == item.word.id ? menu : .constant(nil))
                }
            }
            .padding(AppSpacing.space16)
            .padding(.bottom, store.isMyBook ? 48 + AppSpacing.space24 : 0)
        }
        .scrollIndicators(.hidden)
        .background(AppColor.background)
        .overlay {
            if store.showsSpinner {
                ProgressView()
                    .controlSize(.large)
                    .tint(AppColor.textPrimary)
            } else if store.isMyBook, store.words.isEmpty {
                Text("학습할 단어를\n생성 및 추가해 주세요")
                    .font(AppFont.footnote)
                    .foregroundStyle(AppColor.textPrimary)
                    .multilineTextAlignment(.center)
            }
        }
        .overlay(alignment: .bottomTrailing) {
            if store.isMyBook {
                Button {
                    store.send(.addButtonTapped)
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(AppColor.onInverse)
                        .frame(width: 48, height: 48)
                        .background(AppColor.inverse, in: Circle())
                        .accessibilityLabel("단어 추가")
                }
                .accessibilityIdentifier("bookDetail.add")
                .padding(.trailing, AppSpacing.space20)
                .padding(.bottom, AppSpacing.space24)
            }
        }
        .navigationTitle(Text(verbatim: store.key.topic.title))
        .navigationBarTitleDisplayMode(.inline)
        .minimalBackButton()
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(store.learningButtonTitle) { store.send(.startLearningButtonTapped) }
                    .disabled(store.activeChangeStatus != .idle)
                    .accessibilityIdentifier("bookDetail.startLearning")
            }
        }
        .toast(message: store.toast) { store.send(.toastDismissed) }
        .onAppear { store.send(.appeared) }
        .alert($store.scope(\.$alert, action: \.alert))
    }
}

#if DEBUG
    #Preview("VocabBookDetailView") {
        NavigationStack {
            VocabBookDetailView(store: Store(
                initialState: VocabBookDetailFeature.State(key: VocabBookKey(topic: .myBook, level: nil))
            ) {
                VocabBookDetailFeature()
            } withDependencies: {
                $0.vocabBookDetailClient.fetchWords = { _, _ in
                    [LearningVocab(word: .mock(), learningCount: 3, accuracy: 0.66)]
                }
                $0.vocabBookDetailClient.isActive = { _ in true }
                $0.vocabBookDetailClient.reportError = { _ in }
            })
        }
    }
#endif
