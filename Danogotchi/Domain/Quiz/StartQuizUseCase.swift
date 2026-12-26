import Foundation

@MainActor
public protocol StartQuizUseCase: Sendable {
    /// 학습중 단어장 단어를 합쳐 출제 세트를 선정
    func execute() async throws -> StartQuizResult
}

public struct DefaultStartQuizUseCase: StartQuizUseCase {
    static let maxQuizWordCount = 20

    let vocabBookRepository: VocabBookRepository
    let learningHistoryRepository: LearningHistoryRepository
    let analytics: AnalyticsTracking
    let makeRandomNumberGenerator: @Sendable () -> any RandomNumberGenerator

    public init(
        vocabBookRepository: VocabBookRepository,
        learningHistoryRepository: LearningHistoryRepository,
        analytics: AnalyticsTracking,
        makeRandomNumberGenerator: @escaping @Sendable () -> any RandomNumberGenerator
    ) {
        self.vocabBookRepository = vocabBookRepository
        self.learningHistoryRepository = learningHistoryRepository
        self.analytics = analytics
        self.makeRandomNumberGenerator = makeRandomNumberGenerator
    }

    /// 골라낼 필요가 없으면 학습 기록을 읽지 않고 섞기만 함
    public func execute() async throws -> StartQuizResult {
        let allWords = try vocabBookRepository.readActiveBooks().learningVocabs
        guard !allWords.isEmpty else { return .noWords }

        guard allWords.count >= QuizData.choiceCount else { return .notEnoughWords }

        let stats = allWords.count > Self.maxQuizWordCount ? try await learningHistoryRepository.fetchStatsByVocab() : [:]
        var generator = makeRandomNumberGenerator()
        let words = allWords.selectQuizVocabs(stats: stats, limit: Self.maxQuizWordCount, using: &generator)
        analytics.track(.quizStarted(wordCount: words.count))
        return .success(QuizData(words: words, allWord: allWords))
    }
}
