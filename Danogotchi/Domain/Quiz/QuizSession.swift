import Foundation

public struct QuizSession: Equatable, Sendable, Identifiable {
    public let id: UUID
    public let startedAt: Date
    public let questionCount: Int

    public init(id: UUID, startedAt: Date, questionCount: Int) {
        self.id = id
        self.startedAt = startedAt
        self.questionCount = questionCount
    }
}
