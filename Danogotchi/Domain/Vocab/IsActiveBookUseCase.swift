import Foundation

@MainActor
protocol IsActiveBookUseCase: Sendable {
    /// 단어장 학습중 여부, 받지 않은 단어장이면 false
    func execute(key: VocabBookKey) throws -> Bool
}

final class DefaultIsActiveBookUseCase: IsActiveBookUseCase {
    private let vocabBookRepository: VocabBookRepository

    init(vocabBookRepository: VocabBookRepository) {
        self.vocabBookRepository = vocabBookRepository
    }

    func execute(key: VocabBookKey) throws -> Bool {
        try vocabBookRepository.readBookSummary(key: key)?.isActive ?? false
    }
}
