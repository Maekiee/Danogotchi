import Foundation

protocol StartQuizUseCase {
    /// 학습중 단어장 단어를 합쳐 출제 세트를 선정
    func execute() throws -> StartQuizResult
}

final class DefaultStartQuizUseCase: StartQuizUseCase {
    static let maxQuizWordCount = 20
    static let minimumWordCount = 4
    private let vocabBookRepository: VocabBookRepository
    private let learningHistoryRepository: LearningHistoryRepository
    private let analytics: AnalyticsTracking

    init(
        vocabBookRepository: VocabBookRepository,
        learningHistoryRepository: LearningHistoryRepository,
        analytics: AnalyticsTracking
    ) {
        self.vocabBookRepository = vocabBookRepository
        self.learningHistoryRepository = learningHistoryRepository
        self.analytics = analytics
    }

    func execute() throws -> StartQuizResult {
        let allWords = try vocabBookRepository.readActiveBooks().learningVocabs
        guard !allWords.isEmpty else { return .noWords }

        guard allWords.count >= Self.minimumWordCount else {
            return .notEnoughWords
        }

        if allWords.count <= Self.maxQuizWordCount {
            analytics.track(.quizStarted(wordCount: allWords.count))
            return .success(QuizData(words: allWords.shuffled(), allWord: allWords))
        }

        let stats = try learningHistoryRepository.fetchAllHistory().statsByVocab()
        var generator = SystemRandomNumberGenerator()
        let selected = allWords.selectQuizVocabs(
            stats: stats,
            limit: Self.maxQuizWordCount,
            using: &generator
        )
        analytics.track(.quizStarted(wordCount: selected.count))
        return .success(QuizData(words: selected, allWord: allWords))
    }
}
