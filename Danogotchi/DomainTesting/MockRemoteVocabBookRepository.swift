#if DEBUG
    import ConcurrencyExtras
    import Domain
    import Foundation
    import IssueReporting

    public struct MockRemoteVocabBookRepository: RemoteVocabBookRepository {
        var fetchBooksHandler: @Sendable () async throws -> [RemoteVocabBook]
        var fetchVocabsHandler: @Sendable (VocabBookKey) async throws -> [Vocab]
        let fetchVocabsCalls = LockIsolated<[VocabBookKey]>([])

        public init(
            fetchBooksHandler: @escaping @Sendable () async throws -> [RemoteVocabBook] = {
                reportIssue("RemoteVocabBookRepository.fetchBooks is unimplemented")
                throw UnimplementedError()
            },
            fetchVocabsHandler: @escaping @Sendable (VocabBookKey) async throws -> [Vocab] = { _ in
                reportIssue("RemoteVocabBookRepository.fetchVocabs is unimplemented")
                throw UnimplementedError()
            }
        ) {
            self.fetchBooksHandler = fetchBooksHandler
            self.fetchVocabsHandler = fetchVocabsHandler
        }

        public func fetchBooks() async throws -> [RemoteVocabBook] {
            try await fetchBooksHandler()
        }

        public func fetchVocabs(key: VocabBookKey) async throws -> [Vocab] {
            fetchVocabsCalls.withValue { $0.append(key) }
            return try await fetchVocabsHandler(key)
        }
    }
#endif
