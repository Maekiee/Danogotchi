import ComposableArchitecture
import Foundation

@DependencyClient
struct LibraryClient {
    var fetchBooks: @MainActor @Sendable (_ remoteBooks: [RemoteVocabBook]) throws -> [VocabBookCardInfo]
    var fetchRemoteBooks: @Sendable () async throws -> [RemoteVocabBook]
    var activeBookChanges: @Sendable () -> AsyncStream<Void> = { AsyncStream { $0.finish() } }
    var reportError: @Sendable (_ error: Error) -> Void
}

extension LibraryClient: TestDependencyKey {
    static let testValue = Self()
}

extension LibraryClient {
    static func live(useCase: FetchVocabBooksUseCase, reportError: @escaping @Sendable (Error) -> Void) -> Self {
        Self(
            fetchBooks: { try useCase.execute(remoteBooks: $0) },
            fetchRemoteBooks: { try await useCase.fetchRemoteBooks() },
            activeBookChanges: { useCase.activeBookChanged },
            reportError: reportError
        )
    }
}

extension DependencyValues {
    var libraryClient: LibraryClient {
        get { self[LibraryClient.self] }
        set { self[LibraryClient.self] = newValue }
    }
}
