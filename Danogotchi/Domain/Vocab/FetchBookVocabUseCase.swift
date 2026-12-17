import Foundation

@MainActor
protocol FetchVocabsUseCase: Sendable {
    var activeBookChanged: AsyncStream<Void> { get }
    /// 단어 조회, CoreData → loaded → 서버 순
    func execute(key: VocabBookKey, loaded: [Vocab]) async throws -> [VocabDisplayInfo]
    /// 학습중 단어장의 전체 단어, 없으면 빈 배열
    func executeActive() async throws -> [VocabDisplayInfo]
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
        vocabBookRepository.activeBookChanged
    }
    
    func execute(key: VocabBookKey, loaded: [Vocab]) async throws -> [VocabDisplayInfo] {
        // 기다리는 동안 바뀐 단어·저장 상태를 놓치지 않도록 기록부터 조회
        let stats = try await learningHistoryRepository.fetchStatsByVocab()
        let vocabs: [Vocab]
        if let book = try vocabBookRepository.readBookSummary(key: key) {
            let local = try vocabBookRepository.fetchVocabs(inBookId: book.id)
            vocabs = key.topic == .myBook ? local.reversed() : local
        } else if !loaded.isEmpty {
            vocabs = loaded
        } else {
            vocabs = try await remoteVocabBookRepository.fetchVocabs(key: key)
        }
        return try join(vocabs, stats: stats, savedSourceIDs: key.topic == .myBook ? [] : savedSourceIDs())
    }

    func executeActive() async throws -> [VocabDisplayInfo] {
        let stats = try await learningHistoryRepository.fetchStatsByVocab()
        return try join(vocabBookRepository.readActiveBooks().learningVocabs, stats: stats, savedSourceIDs: savedSourceIDs())
    }

    /// 나의 단어장에 복사된 단어들의 원본 id 집합
    private func savedSourceIDs() throws -> Set<UUID> {
        guard let myBook = try vocabBookRepository.readBookSummary(key: VocabBookKey(topic: .myBook, level: nil)) else { return [] }
        return try Set(vocabBookRepository.fetchVocabs(inBookId: myBook.id).compactMap(\.sourceWordId))
    }

    /// 단어에 학습 기록·저장 여부 결합
    private func join(_ vocabs: [Vocab], stats: [UUID: LearningStats], savedSourceIDs: Set<UUID>) -> [VocabDisplayInfo] {
        vocabs.map { vocab in
            VocabDisplayInfo(
                word: vocab,
                stats: stats[vocab.id],
                isSaved: vocab.isSaveable && savedSourceIDs.contains(vocab.id)
            )
        }
    }
}
