import Foundation

protocol ToggleSaveVocabUseCase {
    /// 추천 단어 저장·해제 전환, 저장되면 true 반환
    func execute(vocab: Vocab) throws -> Bool
}

final class DefaultToggleSaveVocabUseCase: ToggleSaveVocabUseCase {
    private let vocabBookRepository: VocabBookRepository
    private let vocabRepository: VocabRepository

    init(
        vocabBookRepository: VocabBookRepository,
        vocabRepository: VocabRepository
    ) {
        self.vocabBookRepository = vocabBookRepository
        self.vocabRepository = vocabRepository
    }

    func execute(vocab: Vocab) throws -> Bool {
        guard let myBook = try vocabBookRepository.readAllBooks(bookType: .myBook).first else {
            throw PersistenceError.entityNotFound
        }
        if let savedVocab = try vocabBookRepository.findVocab(inBookId: myBook.id, sourceWordId: vocab.id) {
            try vocabRepository.deleteVocab(id: savedVocab.id)
            return false
        }
        _ = try vocabBookRepository.addVocab(bookId: myBook.id, from: vocab)
        return true
    }
}
