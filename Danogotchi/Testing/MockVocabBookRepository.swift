#if DEBUG
    import ConcurrencyExtras
    import Foundation
    import IssueReporting

    @MainActor
    struct MockVocabBookRepository: VocabBookRepository {
        var activeBookChangedHandler: @Sendable () -> AsyncStream<Void> = {
            reportIssue("VocabBookRepository.activeBookChanged is unimplemented")
            return .finished
        }

        var readActiveBooksHandler: @MainActor @Sendable () throws -> [VocabBook] = {
            reportIssue("VocabBookRepository.readActiveBooks is unimplemented")
            throw UnimplementedError()
        }

        var setActiveHandler: @MainActor @Sendable (UUID, Bool) throws -> Void = { _, _ in
            reportIssue("VocabBookRepository.setActive is unimplemented")
            throw UnimplementedError()
        }

        var importBookHandler: @MainActor @Sendable (VocabBookKey, [Vocab], Bool) throws -> VocabBook = { _, _, _ in
            reportIssue("VocabBookRepository.importBook is unimplemented")
            throw UnimplementedError()
        }

        var readBookSummariesHandler: @MainActor @Sendable () throws -> [VocabBookSummary] = {
            reportIssue("VocabBookRepository.readBookSummaries is unimplemented")
            throw UnimplementedError()
        }

        var readAllBooksHandler: @MainActor @Sendable (BookTopic) throws -> [VocabBook] = { _ in
            reportIssue("VocabBookRepository.readAllBooks is unimplemented")
            throw UnimplementedError()
        }

        var addVocabHandler: @MainActor @Sendable (Vocab, UUID) throws -> Vocab = { _, _ in
            reportIssue("VocabBookRepository.addVocab is unimplemented")
            throw UnimplementedError()
        }

        var fetchVocabsHandler: @MainActor @Sendable (UUID) throws -> [Vocab] = { _ in
            reportIssue("VocabBookRepository.fetchVocabs is unimplemented")
            throw UnimplementedError()
        }

        var findVocabHandler: @MainActor @Sendable (UUID, UUID) throws -> Vocab? = { _, _ in
            reportIssue("VocabBookRepository.findVocab is unimplemented")
            throw UnimplementedError()
        }

        nonisolated var activeBookChanged: AsyncStream<Void> { activeBookChangedHandler() }

        func readActiveBooks() throws -> [VocabBook] {
            try readActiveBooksHandler()
        }

        func setActive(id: UUID, isActive: Bool) throws {
            try setActiveHandler(id, isActive)
        }

        func importBook(key: VocabBookKey, vocabs: [Vocab], isActive: Bool) throws -> VocabBook {
            try importBookHandler(key, vocabs, isActive)
        }

        func readBookSummaries() throws -> [VocabBookSummary] {
            try readBookSummariesHandler()
        }

        func readAllBooks(bookType: BookTopic) throws -> [VocabBook] {
            try readAllBooksHandler(bookType)
        }

        func addVocab(_ vocab: Vocab, toBookId id: UUID) throws -> Vocab {
            try addVocabHandler(vocab, id)
        }

        func fetchVocabs(inBookId id: UUID) throws -> [Vocab] {
            try fetchVocabsHandler(id)
        }

        func findVocab(inBookId id: UUID, sourceWordId: UUID) throws -> Vocab? {
            try findVocabHandler(id, sourceWordId)
        }
    }
#endif
