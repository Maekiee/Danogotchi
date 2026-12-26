import Foundation

@MainActor
public protocol FetchActiveVocabsUseCase: Sendable {
    /// 학습중 단어장의 전체 단어, 없으면 빈 배열
    func execute() async throws -> [LearningVocab]
}

public struct DefaultFetchActiveVocabsUseCase: FetchActiveVocabsUseCase {
    let vocabBookRepository: VocabBookRepository
    let learningHistoryRepository: LearningHistoryRepository

    public init(vocabBookRepository: VocabBookRepository, learningHistoryRepository: LearningHistoryRepository) {
        self.vocabBookRepository = vocabBookRepository
        self.learningHistoryRepository = learningHistoryRepository
    }

    public func execute() async throws -> [LearningVocab] {
        async let stats = learningHistoryRepository.fetchStatsByVocab()
        let vocabs = try vocabBookRepository.readActiveBooks().learningVocabs
        let savedSourceIDs = try vocabBookRepository.savedSourceIDs()
        return try await vocabs.joined(stats: stats, savedSourceIDs: savedSourceIDs)
    }
}
