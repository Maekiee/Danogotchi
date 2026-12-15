import Foundation

struct QuizResult: Equatable {
    let correct: Int
    let total: Int
    let incorrectWords: [Vocab]
    let experience: ExperienceGain
}
