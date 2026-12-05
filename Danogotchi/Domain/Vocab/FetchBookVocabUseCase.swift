import Foundation

protocol FetchVocabsUseCase {
    var activeBookChanged: AsyncStream<Void> { get }
    /// 단어 조회, CoreData → loaded → 서버 순
    @MainActor func execute(key: VocabBookKey, loaded: [Vocab]) async throws -> [VocabDisplayInfo]
    /// 학습중 단어장의 전체 단어, 없으면 빈 배열
    func executeActive() throws -> [VocabDisplayInfo]
}

final class DefaultFetchVocabsUseCase: FetchVocabsUseCase {
    private let vocabBookRepository: VocabBookRepository
    private let remoteVocabBookRepository: RemoteVocabBookRepository
    private let learningHistoryRepository: LearningHistoryRepository

    init(
        vocabBookRepository: VocabBookRepository,
        remoteVocabBookRepository: RemoteVocabBookRepository,
        learningHistoryRepository: LearningHistoryRepository
    ) {
        self.vocabBookRepository = vocabBookRepository
        self.remoteVocabBookRepository = remoteVocabBookRepository
        self.learningHistoryRepository = learningHistoryRepository
    }

    var activeBookChanged: AsyncStream<Void> {
        return vocabBookRepository.activeBookChanged
    }
    
    @MainActor
    func execute(key: VocabBookKey, loaded: [Vocab]) async throws -> [VocabDisplayInfo] {
        let vocabs: [Vocab]
        if let book = try vocabBookRepository.readBookSummary(key: key) {
            let local = try vocabBookRepository.fetchVocabs(inBookId: book.id)
            vocabs = key.topic == .myBook ? local.reversed() : local
        } else if !loaded.isEmpty {
            vocabs = loaded
        } else {
            vocabs = try await remoteVocabBookRepository.fetchVocabs(key: key)
        }
        return try joinWithHistory(vocabs, savedSourceIDs: key.topic == .myBook ? [] : savedSourceIDs())
    }

    func executeActive() throws -> [VocabDisplayInfo] {
        return try joinWithHistory(vocabBookRepository.readActiveBooks().learningVocabs, savedSourceIDs: savedSourceIDs())
    }

    /// 나의 단어장에 복사된 단어들의 원본 id 집합
    private func savedSourceIDs() throws -> Set<UUID> {
        guard let myBook = try vocabBookRepository.readBookSummary(key: VocabBookKey(topic: .myBook, level: nil)) else { return [] }
        return try Set(vocabBookRepository.fetchVocabs(inBookId: myBook.id).compactMap { $0.sourceWordId })
    }

    // 단어에 학습 기록·저장 여부 결합
    private func joinWithHistory(_ vocabs: [Vocab], savedSourceIDs: Set<UUID>) throws -> [VocabDisplayInfo] {
        let stats = try learningHistoryRepository.fetchAllHistory().statsByVocab()
        return vocabs.map { vocab in
            VocabDisplayInfo(
                word: vocab,
                stats: stats[vocab.id],
                isSaved: vocab.isSaveable && savedSourceIDs.contains(vocab.id)
            )
        }
    }
}
