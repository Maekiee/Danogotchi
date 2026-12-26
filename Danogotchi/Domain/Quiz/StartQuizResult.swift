import Foundation

public enum StartQuizResult: Sendable {
    case success(QuizData)
    case noWords
    case notEnoughWords
}
