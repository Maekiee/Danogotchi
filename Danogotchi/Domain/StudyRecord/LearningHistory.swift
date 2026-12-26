import Foundation

public struct LearningHistory: Hashable, Sendable {
    public let id: UUID
    public let vocabId: UUID
    public let isCorrect: Bool
    public let createAt: Date
    public var sourceWordIdSnapshot: UUID?
    public var wordSnapshot: String = ""
    public var meaningSnapshot: String = ""
    public var topicSnapshot: String?
    public var partOfSpeechSnapshot: String?
    var sessionId: UUID?
    var questionIndex: Int?

    public init(
        id: UUID,
        vocabId: UUID,
        isCorrect: Bool,
        createAt: Date,
        sourceWordIdSnapshot: UUID? = nil,
        wordSnapshot: String = "",
        meaningSnapshot: String = "",
        topicSnapshot: String? = nil,
        partOfSpeechSnapshot: String? = nil,
        sessionId: UUID? = nil,
        questionIndex: Int? = nil
    ) {
        self.id = id
        self.vocabId = vocabId
        self.isCorrect = isCorrect
        self.createAt = createAt
        self.sourceWordIdSnapshot = sourceWordIdSnapshot
        self.wordSnapshot = wordSnapshot
        self.meaningSnapshot = meaningSnapshot
        self.topicSnapshot = topicSnapshot
        self.partOfSpeechSnapshot = partOfSpeechSnapshot
        self.sessionId = sessionId
        self.questionIndex = questionIndex
    }

    var statsWordId: UUID { sourceWordIdSnapshot ?? vocabId }
}
