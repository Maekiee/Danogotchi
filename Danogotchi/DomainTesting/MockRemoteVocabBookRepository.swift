#if DEBUG
    import ConcurrencyExtras
    import Foundation
    import IssueReporting

    struct MockRemoteVocabBookRepository: RemoteVocabBookRepository {
        var fetchBooksHandler: @Sendable () async throws -> [RemoteVocabBook] = {
            reportIssue("RemoteVocabBookRepository.fetchBooks is unimplemented")
            throw UnimplementedError()
        }

        var fetchVocabsHandler: @Sendable (VocabBookKey) async throws -> [Vocab] = { _ in
            reportIssue("RemoteVocabBookRepository.fetchVocabs is unimplemented")
            throw UnimplementedError()
        }

        let fetchVocabsCalls = LockIsolated<[VocabBookKey]>([])

        func fetchBooks() async throws -> [RemoteVocabBook] {
            try await fetchBooksHandler()
        }

        func fetchVocabs(key: VocabBookKey) async throws -> [Vocab] {
            fetchVocabsCalls.withValue { $0.append(key) }
            return try await fetchVocabsHandler(key)
        }
    }
#endif
