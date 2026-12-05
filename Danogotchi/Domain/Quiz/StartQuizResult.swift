import Foundation

enum StartQuizResult {
    case success(QuizData)
    case noWords
    case notEnoughWords
}
