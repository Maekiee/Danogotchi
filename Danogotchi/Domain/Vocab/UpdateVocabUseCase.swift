import Foundation

@MainActor
protocol UpdateVocabUseCase: Sendable {
    /// 직접 추가한 단어 수정
    func execute(id: UUID, word: String, meaning: String, partOfSpeech: PartOfSpeech) throws
}

final class DefaultUpdateVocabUseCase: UpdateVocabUseCase {
    private let vocabRepository: VocabRepository

    init(vocabRepository: VocabRepository) {
        self.vocabRepository = vocabRepository
    }

    func execute(id: UUID, word: String, meaning: String, partOfSpeech: PartOfSpeech) throws {
        try vocabRepository.updateVocab(
            id: id,
            word: word,
            meaning: meaning,
            partOfSpeech: partOfSpeech
        )
    }
}
