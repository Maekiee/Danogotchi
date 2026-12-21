import Foundation

@MainActor
protocol StartQuizUseCase: Sendable {
    /// 학습중 단어장 단어를 합쳐 출제 세트를 선정
    func execute() async throws -> StartQuizResult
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

    func execute() async throws -> StartQuizResult {
        let allWords = try vocabBookRepository.readActiveBooks().learningVocabs
        guard !allWords.isEmpty else { return .noWords }

        guard allWords.count >= Self.minimumWordCount else {
            return .notEnoughWords
        }

        let words: [Vocab]
        if allWords.count <= Self.maxQuizWordCount {
            words = allWords.shuffled()
        } else {
            let stats = try await learningHistoryRepository.fetchStatsByVocab()
            var generator = SystemRandomNumberGenerator()
            words = allWords.selectQuizVocabs(
                stats: stats,
                limit: Self.maxQuizWordCount,
                using: &generator
            )
        }
        analytics.track(.quizStarted(wordCount: words.count))
        return .success(QuizData(words: words, allWord: allWords))
    }
}
