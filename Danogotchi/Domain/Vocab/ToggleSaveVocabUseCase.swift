import Foundation

@MainActor
protocol ToggleSaveVocabUseCase: Sendable {
    /// 추천 단어 저장·해제 전환, 저장되면 true 반환
    func execute(vocab: Vocab) throws -> Bool
}

final class DefaultToggleSaveVocabUseCase: ToggleSaveVocabUseCase {
    private let vocabBookRepository: VocabBookRepository
    private let vocabRepository: VocabRepository
    private let analytics: AnalyticsTracking

    init(
        vocabBookRepository: VocabBookRepository,
        vocabRepository: VocabRepository,
        analytics: AnalyticsTracking
    ) {
        self.vocabBookRepository = vocabBookRepository
        self.vocabRepository = vocabRepository
        self.analytics = analytics
    }

    func execute(vocab: Vocab) throws -> Bool {
        guard let myBook = try vocabBookRepository.readAllBooks(bookType: .myBook).first else {
            throw PersistenceError.entityNotFound
        }
        if let savedVocab = try vocabBookRepository.findVocab(inBookId: myBook.id, sourceWordId: vocab.id) {
            try vocabRepository.deleteVocab(id: savedVocab.id)
            analytics.track(.recommendedVocabToggled(isSaved: false))
            return false
        }
        _ = try vocabBookRepository.addVocab(bookId: myBook.id, from: vocab)
        analytics.track(.recommendedVocabToggled(isSaved: true))
        return true
    }
}
