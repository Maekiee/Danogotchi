import Foundation

@MainActor
public protocol IsActiveBookUseCase: Sendable {
    /// 단어장 학습중 여부, 받지 않은 단어장이면 nil
    func execute(key: VocabBookKey) throws -> Bool?
}

public struct DefaultIsActiveBookUseCase: IsActiveBookUseCase {
    let vocabBookRepository: VocabBookRepository

    public init(vocabBookRepository: VocabBookRepository) {
        self.vocabBookRepository = vocabBookRepository
    }

    public func execute(key: VocabBookKey) throws -> Bool? {
        try vocabBookRepository.readBookSummary(key: key)?.isActive
    }
}
