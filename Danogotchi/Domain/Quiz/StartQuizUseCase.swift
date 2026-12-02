import Foundation

protocol StartQuizUseCase {
    /// 학습중 단어장 단어를 합쳐 출제 세트를 선정
    func execute() throws -> StartQuizResult
}

final class DefaultStartQuizUseCase: StartQuizUseCase {
    private let vocabBookRepository: VocabBookRepository
    private let learningHistoryRepository: LearningHistoryRepository
    
    static let maxQuizWordCount = 20
    static let minimumWordCount = 4

    init(
        vocabBookRepository: VocabBookRepository,
        learningHistoryRepository: LearningHistoryRepository
    ) {
        self.vocabBookRepository = vocabBookRepository
        self.learningHistoryRepository = learningHistoryRepository
    }

    func execute() throws -> StartQuizResult {
        let allWords = try vocabBookRepository.readActiveBooks().learningVocabs
        guard !allWords.isEmpty else { return .noWords }

        guard allWords.count >= Self.minimumWordCount else {
            return .notEnoughWords
        }

        // allWord는 4지선다 오답 보기 풀이므로 세트 크기와 무관하게 항상 전체를 넘긴다
        if allWords.count <= Self.maxQuizWordCount {
            return .success(QuizData(words: allWords.shuffled(), allWord: allWords))
        }

        let stats = try learningHistoryRepository.fetchAllHistory().statsByVocab()
        var generator = SystemRandomNumberGenerator()
        let selected = allWords.selectQuizVocabs(
            stats: stats,
            limit: Self.maxQuizWordCount,
            using: &generator
        )
        return .success(QuizData(words: selected, allWord: allWords))
    }
}
