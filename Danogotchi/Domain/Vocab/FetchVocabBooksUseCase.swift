import Foundation

@MainActor
protocol FetchVocabBooksUseCase: Sendable {
    nonisolated var activeBookChanged: AsyncStream<Void> { get }
    /// 서버 단어장 목록 조회, 실패 시 오류 전달
    nonisolated func fetchRemoteBooks() async throws -> [RemoteVocabBook]
    /// 단어장 카드 목록, 나의 단어장 → 서버 목록 → 서버에 없는 받은 단어장 순
    func execute(remoteBooks: [RemoteVocabBook]) throws -> [VocabBookCardInfo]
}

final class DefaultFetchVocabBooksUseCase: FetchVocabBooksUseCase {
    private let vocabBookRepository: VocabBookRepository
    private let remoteVocabBookRepository: RemoteVocabBookRepository

    init(
        vocabBookRepository: VocabBookRepository,
        remoteVocabBookRepository: RemoteVocabBookRepository
    ) {
        self.vocabBookRepository = vocabBookRepository
        self.remoteVocabBookRepository = remoteVocabBookRepository
    }

    nonisolated var activeBookChanged: AsyncStream<Void> {
        vocabBookRepository.activeBookChanged
    }

    nonisolated func fetchRemoteBooks() async throws -> [RemoteVocabBook] {
        try await remoteVocabBookRepository.fetchBooks()
    }

    func execute(remoteBooks: [RemoteVocabBook]) throws -> [VocabBookCardInfo] {
        let localBooks = try vocabBookRepository.readBookSummaries()
        let localKeys = localBooks.map(\.key)
        let remoteKeys = remoteBooks.sorted { $0.order < $1.order }.map(\.key)
        let activeKeys = Set(localBooks.filter(\.isActive).map(\.key))

        var seen = Set<VocabBookKey>()
        let keys = (localKeys.filter { $0.topic == .myBook } + remoteKeys + localKeys).filter { seen.insert($0).inserted }
        return keys.map { VocabBookCardInfo(key: $0, isActive: activeKeys.contains($0)) }
    }
}
