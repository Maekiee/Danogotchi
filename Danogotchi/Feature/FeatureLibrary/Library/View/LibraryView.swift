import ComposableArchitecture
import DesignSystem
import Domain
import SwiftUI

struct LibraryView: View {
    @Bindable var store: StoreOf<LibraryFeature>

    var body: some View {
        ScrollView {
            LazyVStack(spacing: AppSpacing.space16) {
                ForEach(store.books, id: \.key) { book in
                    VocabTopicCard(book: book) { store.send(.bookButtonTapped(book.key)) }
                }
            }
            .padding(AppSpacing.space16)
        }
        .scrollIndicators(.hidden)
        .background(AppColor.background)
        .navigationTitle(Text(verbatim: "Vocabulary"))
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("단어장 닫기", systemImage: "xmark") { store.send(.closeButtonTapped) }
                    .accessibilityIdentifier("library.close")
            }
        }
        .onAppear { store.send(.appeared) }
        .task { await store.send(.task).finish() }
        .alert($store.scope(\.$alert, action: \.alert))
    }
}

#if DEBUG
    #Preview("LibraryView") {
        NavigationStack {
            LibraryView(store: Store(initialState: LibraryFeature.State()) {
                LibraryFeature()
            } withDependencies: {
                $0.libraryClient.fetchBooks = { _ in
                    [
                        VocabBookStatus(key: VocabBookKey(topic: .myBook, level: nil), isActive: false),
                        VocabBookStatus(key: VocabBookKey(topic: .travel, level: .a1), isActive: true)
                    ]
                }
                $0.libraryClient.fetchRemoteBooks = { [] }
                $0.libraryClient.reportError = { _ in }
            })
        }
    }
#endif
