import ComposableArchitecture
import Foundation

@DependencyClient
struct LibraryClient {
    /// 단어장 카드 목록, viewContext를 읽으므로 메인에서 실행
    var fetchBooks: @MainActor @Sendable (_ remoteBooks: [RemoteVocabBook]) throws -> [VocabBookCardInfo]
    var fetchRemoteBooks: @Sendable () async throws -> [RemoteVocabBook]
    /// 학습중 단어장이 바뀔 때마다 값을 낸다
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
