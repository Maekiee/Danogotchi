import Foundation

@MainActor
public protocol FetchVocabBooksUseCase: Sendable {
    /// 단어장 목록, 나의 단어장 → 서버 목록 → 서버에 없는 받은 단어장 순
    func execute(remoteBooks: [RemoteVocabBook]) throws -> [VocabBookStatus]
}

public struct DefaultFetchVocabBooksUseCase: FetchVocabBooksUseCase {
    let vocabBookRepository: VocabBookRepository

    public init(vocabBookRepository: VocabBookRepository) {
        self.vocabBookRepository = vocabBookRepository
    }

    public func execute(remoteBooks: [RemoteVocabBook]) throws -> [VocabBookStatus] {
        let localBooks = try vocabBookRepository.readBookSummaries()
        let localKeys = localBooks.map(\.key)
        let remoteKeys = remoteBooks.sorted { $0.order < $1.order }.map(\.key)
        let activeKeys = Set(localBooks.filter(\.isActive).map(\.key))

        var seen = Set<VocabBookKey>()
        let keys = (localKeys.filter { $0.topic == .myBook } + remoteKeys + localKeys).filter { seen.insert($0).inserted }
        return keys.map { VocabBookStatus(key: $0, isActive: activeKeys.contains($0)) }
    }
}
