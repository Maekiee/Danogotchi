import Foundation

public struct QuizResult: Equatable, Sendable {
    public let correct: Int
    public let total: Int
    public let incorrectWords: [Vocab]
    public let experience: ExperienceGain

    public init(correct: Int, total: Int, incorrectWords: [Vocab], experience: ExperienceGain) {
        self.correct = correct
        self.total = total
        self.incorrectWords = incorrectWords
        self.experience = experience
    }
}
