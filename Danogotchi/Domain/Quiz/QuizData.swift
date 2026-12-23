import Foundation

struct QuizData: Equatable {
    static let choiceCount = 4

    let words: [Vocab]
    let allWord: [Vocab]
}

extension QuizData {
    /// 다른 단어의 뜻과 정답을 섞은 보기
    func choices(for word: Vocab, using generator: inout some RandomNumberGenerator) -> [String] {
        let others = allWord.filter { $0.id != word.id }.shuffled(using: &generator).prefix(Self.choiceCount - 1)
        return (others + [word]).map(\.meaning).shuffled(using: &generator)
    }
}
