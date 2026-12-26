import Foundation

@MainActor
public protocol DeleteVocabUseCase: Sendable {
    func execute(vocab: Vocab) throws
}

public struct DefaultDeleteVocabUseCase: DeleteVocabUseCase {
    let vocabRepository: VocabRepository

    public init(vocabRepository: VocabRepository) {
        self.vocabRepository = vocabRepository
    }

    public func execute(vocab: Vocab) throws {
        try vocabRepository.deleteVocab(id: vocab.id)
    }
}
