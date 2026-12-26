import Foundation

@MainActor
public protocol RecordQuizAnswerUseCase: Sendable {
    /// 답안 저장 후 얻은 경험치 반환
    func execute(answer: QuizAnswer) throws -> Int
}

public struct DefaultRecordQuizAnswerUseCase: RecordQuizAnswerUseCase {
    let learningHistoryRepository: LearningHistoryRepository

    public init(learningHistoryRepository: LearningHistoryRepository) {
        self.learningHistoryRepository = learningHistoryRepository
    }

    /// 이번 답안을 뺀 지난 기록으로 경험치 계산
    public func execute(answer: QuizAnswer) throws -> Int {
        guard answer.isValid else { throw StudyStatsDataError.invalidRecord }
        let value = answer.history
        let stats = try learningHistoryRepository.fetchHistory(vocabId: value.vocabId)
            .filter { $0.id != value.id }
            .statsByVocab()[value.vocabId]
        try learningHistoryRepository.addHistory(answer)
        return value.isCorrect ? stats.experienceReward : 0
    }
}
