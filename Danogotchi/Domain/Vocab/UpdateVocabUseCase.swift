import Foundation

@MainActor
public protocol UpdateVocabUseCase: Sendable {
    /// 직접 추가한 단어 수정
    func execute(id: UUID, word: String, meaning: String, partOfSpeech: PartOfSpeech) throws
}

public struct DefaultUpdateVocabUseCase: UpdateVocabUseCase {
    let vocabRepository: VocabRepository

    public init(vocabRepository: VocabRepository) {
        self.vocabRepository = vocabRepository
    }

    public func execute(id: UUID, word: String, meaning: String, partOfSpeech: PartOfSpeech) throws {
        try vocabRepository.updateVocab(
            id: id,
            word: word,
            meaning: meaning,
            partOfSpeech: partOfSpeech
        )
    }
}
