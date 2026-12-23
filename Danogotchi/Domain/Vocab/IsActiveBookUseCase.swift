import Foundation

@MainActor
protocol IsActiveBookUseCase: Sendable {
    /// 단어장 학습중 여부, 받지 않은 단어장이면 nil
    func execute(key: VocabBookKey) throws -> Bool?
}

struct DefaultIsActiveBookUseCase: IsActiveBookUseCase {
    let vocabBookRepository: VocabBookRepository

    func execute(key: VocabBookKey) throws -> Bool? {
        try vocabBookRepository.readBookSummary(key: key)?.isActive
    }
}
