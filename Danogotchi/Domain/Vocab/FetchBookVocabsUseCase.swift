import Foundation

@MainActor
public protocol FetchBookVocabsUseCase: Sendable {
    /// 단어 조회, CoreData → loaded → 서버 순
    func execute(key: VocabBookKey, loaded: [Vocab]) async throws -> [LearningVocab]
}

public struct DefaultFetchBookVocabsUseCase: FetchBookVocabsUseCase {
    let vocabBookRepository: VocabBookRepository
    let remoteVocabBookRepository: RemoteVocabBookRepository
    let learningHistoryRepository: LearningHistoryRepository

    public init(
        vocabBookRepository: VocabBookRepository,
        remoteVocabBookRepository: RemoteVocabBookRepository,
        learningHistoryRepository: LearningHistoryRepository
    ) {
        self.vocabBookRepository = vocabBookRepository
        self.remoteVocabBookRepository = remoteVocabBookRepository
        self.learningHistoryRepository = learningHistoryRepository
    }

    public func execute(key: VocabBookKey, loaded: [Vocab]) async throws -> [LearningVocab] {
        async let stats = learningHistoryRepository.fetchStatsByVocab()
        let vocabs: [Vocab]
        if let book = try vocabBookRepository.readBookSummary(key: key) {
            let local = try vocabBookRepository.fetchVocabs(inBookId: book.id)
            vocabs = key.topic == .myBook ? local.reversed() : local
        } else if !loaded.isEmpty {
            vocabs = loaded
        } else {
            vocabs = try await remoteVocabBookRepository.fetchVocabs(key: key)
        }
        let savedSourceIDs = key.topic == .myBook ? [] : try vocabBookRepository.savedSourceIDs()
        return try await vocabs.joined(stats: stats, savedSourceIDs: savedSourceIDs)
    }
}
