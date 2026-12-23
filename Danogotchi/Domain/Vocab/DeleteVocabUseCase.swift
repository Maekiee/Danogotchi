import Foundation

@MainActor
protocol DeleteVocabUseCase: Sendable {
    func execute(vocab: Vocab) throws
}

struct DefaultDeleteVocabUseCase: DeleteVocabUseCase {
    let vocabRepository: VocabRepository

    func execute(vocab: Vocab) throws {
        try vocabRepository.deleteVocab(id: vocab.id)
    }
}
