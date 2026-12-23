import Foundation

@MainActor
protocol ToggleSaveVocabUseCase: Sendable {
    /// 추천 단어 저장·해제 전환, 저장되면 true 반환
    func execute(vocab: Vocab) throws -> Bool
}

struct DefaultToggleSaveVocabUseCase: ToggleSaveVocabUseCase {
    let vocabBookRepository: VocabBookRepository
    let vocabRepository: VocabRepository
    let analytics: AnalyticsTracking
    let makeID: @Sendable () -> UUID
    let now: @Sendable () -> Date

    func execute(vocab: Vocab) throws -> Bool {
        guard let myBook = try vocabBookRepository.readAllBooks(bookType: .myBook).first else {
            throw PersistenceError.entityNotFound
        }
        if let savedVocab = try vocabBookRepository.findVocab(inBookId: myBook.id, sourceWordId: vocab.id) {
            try vocabRepository.deleteVocab(id: savedVocab.id)
            analytics.track(.recommendedVocabToggled(isSaved: false))
            return false
        }
        let copy = vocab.copiedToMyBook(id: makeID(), createAt: now())
        _ = try vocabBookRepository.addVocab(copy, toBookId: myBook.id)
        analytics.track(.recommendedVocabToggled(isSaved: true))
        return true
    }
}
