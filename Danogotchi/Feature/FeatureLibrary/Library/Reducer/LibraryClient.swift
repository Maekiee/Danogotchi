import ComposableArchitecture
import Domain
import Foundation

@DependencyClient
public struct LibraryClient: Sendable {
    var fetchBooks: @MainActor @Sendable (_ remoteBooks: [RemoteVocabBook]) throws -> [VocabBookStatus]
    var fetchRemoteBooks: @Sendable () async throws -> [RemoteVocabBook]
    var activeBookChanges: @Sendable () -> AsyncStream<Void> = { .finished }
    var reportError: @Sendable (_ error: Error) -> Void
}

extension LibraryClient: TestDependencyKey {
    public static let testValue = Self()
}

extension LibraryClient {
    public static func live(
        fetchVocabBooksUseCase: FetchVocabBooksUseCase,
        fetchRemoteVocabBooksUseCase: FetchRemoteVocabBooksUseCase,
        observeActiveBookUseCase: ObserveActiveBookUseCase,
        reportError: @escaping @Sendable (Error) -> Void
    ) -> Self {
        Self(
            fetchBooks: { try fetchVocabBooksUseCase.execute(remoteBooks: $0) },
            fetchRemoteBooks: { try await fetchRemoteVocabBooksUseCase.execute() },
            activeBookChanges: { observeActiveBookUseCase.execute() },
            reportError: reportError
        )
    }
}

extension DependencyValues {
    public var libraryClient: LibraryClient {
        get { self[LibraryClient.self] }
        set { self[LibraryClient.self] = newValue }
    }
}
