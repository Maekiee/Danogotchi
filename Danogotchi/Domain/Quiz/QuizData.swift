import Foundation

public struct QuizData: Equatable, Sendable {
    static let choiceCount = 4

    public let words: [Vocab]
    public let allWord: [Vocab]

    public init(words: [Vocab], allWord: [Vocab]) {
        self.words = words
        self.allWord = allWord
    }
}

extension QuizData {
    /// 다른 단어의 뜻과 정답을 섞은 보기
    public func choices(for word: Vocab, using generator: inout some RandomNumberGenerator) -> [String] {
        let others = allWord.filter { $0.id != word.id }.shuffled(using: &generator).prefix(Self.choiceCount - 1)
        return (others + [word]).map(\.meaning).shuffled(using: &generator)
    }
}
