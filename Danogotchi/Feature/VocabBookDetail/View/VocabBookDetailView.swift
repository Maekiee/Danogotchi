import ComposableArchitecture
import SwiftUI

struct VocabBookDetailView: View {
    @Bindable var store: StoreOf<VocabBookDetailFeature>

    var body: some View {
        ScrollView {
            LazyVStack(spacing: AppSpacing.space16) {
                ForEach(store.words, id: \.word.id) { item in
                    VocabBookDetailCard(
                        item: item, isMyBook: store.isMyBook,
                        onMore: { store.send(.moreTapped(item.word)) },
                        onSave: { store.send(.saveTapped(item.word)) }
                    )
                    .confirmationDialog(menu(for: item.word))
                }
            }
            .padding(AppSpacing.space16)
            // 추가 버튼이 마지막 카드를 가리지 않게 한다
            .padding(.bottom, store.isMyBook ? 48 + AppSpacing.space24 : 0)
        }
        .scrollIndicators(.hidden)
        .background(AppColor.background)
        .overlay {
            if store.isLoadingWords {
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
            if store.isMyBook { addButton }
        }
        .navigationTitle(Text(verbatim: store.key.topic.title))
        .navigationBarTitleDisplayMode(.inline)
        .minimalBackButton()
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(store.isActive ? "학습중" : "학습하기") { store.send(.startLearningTapped) }
                    .disabled(store.isChangingActive)
                    .accessibilityIdentifier("bookDetail.startLearning")
            }
        }
        .toast(message: store.toast) { store.send(.toastDismissed) }
        .onAppear {
            CrashReporter.screenDidAppear("VocabBookDetailViewController")
            store.send(.appeared)
        }
        .alert($store.scope(state: \.alert, action: \.alert))
    }

    /// 메뉴를 연 단어의 카드에만 메뉴를 붙인다(iOS 26부터 메뉴가 붙인 뷰를 가리키며 뜬다)
    private func menu(
        for vocab: Vocab
    ) -> Binding<Store<ConfirmationDialogState<VocabBookDetailFeature.Action.Menu>, VocabBookDetailFeature.Action.Menu>?> {
        let menu = $store.scope(state: \.menu, action: \.menu)
        return Binding(
            get: { store.menuVocabID == vocab.id ? menu.wrappedValue : nil },
            set: { menu.wrappedValue = $0 }
        )
    }

    private var addButton: some View {
        Button {
            store.send(.addButtonTapped)
        } label: {
            Image(systemName: "plus")
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(AppColor.onInverse)
                .frame(width: 48, height: 48)
                .background(AppColor.inverse, in: Circle())
        }
        .accessibilityIdentifier("bookDetail.add")
        .padding(.trailing, AppSpacing.space20)
        .padding(.bottom, AppSpacing.space24)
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
                    [VocabDisplayInfo(
                        word: Vocab(id: UUID(), word: "apple", meaning: "사과", bookType: .myBook, level: nil,
                                    partOfSpeech: .noun, sourceWordId: nil, createAt: Date()),
                        learningCount: 3, accuracy: 0.66
                    )]
                }
                $0.vocabBookDetailClient.isActive = { _ in true }
                $0.vocabBookDetailClient.reportError = { _ in }
            })
        }
    }
#endif
