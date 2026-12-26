import Foundation

public protocol FetchRemoteVocabBooksUseCase: Sendable {
    /// 서버에서 받을 수 있는 단어장 목록 조회
    func execute() async throws -> [RemoteVocabBook]
}

public struct DefaultFetchRemoteVocabBooksUseCase: FetchRemoteVocabBooksUseCase {
    let remoteVocabBookRepository: RemoteVocabBookRepository

    public init(remoteVocabBookRepository: RemoteVocabBookRepository) {
        self.remoteVocabBookRepository = remoteVocabBookRepository
    }

    public func execute() async throws -> [RemoteVocabBook] {
        try await remoteVocabBookRepository.fetchBooks()
    }
}
