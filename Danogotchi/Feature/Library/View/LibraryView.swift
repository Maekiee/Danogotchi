import ComposableArchitecture
import SwiftUI

struct LibraryView: View {
    @Bindable var store: StoreOf<LibraryFeature>

    var body: some View {
        ScrollView {
            LazyVStack(spacing: AppSpacing.space16) {
                ForEach(store.books, id: \.key) { book in
                    VocabTopicCard(book: book) { store.send(.bookTapped(book.key)) }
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
                Button {
                    store.send(.closeButtonTapped)
                } label: {
                    Image(systemName: "xmark")
                }
                .accessibilityIdentifier("library.close")
            }
        }
        .onAppear {
            CrashReporter.screenDidAppear("LibraryViewController")
            store.send(.appeared)
        }
        .alert($store.scope(state: \.alert, action: \.alert))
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
                        VocabBookCardInfo(key: VocabBookKey(topic: .myBook, level: nil), isActive: false),
                        VocabBookCardInfo(key: VocabBookKey(topic: .travel, level: .a1), isActive: true)
                    ]
                }
                $0.libraryClient.fetchRemoteBooks = { [] }
                $0.libraryClient.reportError = { _ in }
            })
        }
    }
#endif
