import Foundation

public struct QuizAnswer: Equatable, Sendable {
    public let history: LearningHistory
    public let session: QuizSession
    public let questionIndex: Int

    public init(id: UUID, word: Vocab, isCorrect: Bool, createAt: Date, session: QuizSession, questionIndex: Int) {
        self.session = session
        self.questionIndex = questionIndex
        history = LearningHistory(
            id: id, vocabId: word.id, isCorrect: isCorrect, createAt: createAt,
            sourceWordIdSnapshot: word.sourceWordId,
            wordSnapshot: word.word, meaningSnapshot: word.meaning,
            topicSnapshot: word.studyTopic,
            partOfSpeechSnapshot: word.partOfSpeech?.rawValue,
            sessionId: session.id, questionIndex: questionIndex
        )
    }

    var isValid: Bool {
        questionIndex >= 0 && questionIndex < session.questionCount
    }
}
