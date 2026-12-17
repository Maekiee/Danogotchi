import Foundation

@MainActor
protocol AddVocabUseCase: Sendable {
    func execute(word: String, meaning: String, partOfSpeech: PartOfSpeech) throws -> Vocab
}

final class DefaultAddVocabUseCase: AddVocabUseCase {
    private let vocabBookRepository: VocabBookRepository
    private let analytics: AnalyticsTracking

    init(vocabBookRepository: VocabBookRepository, analytics: AnalyticsTracking) {
        self.vocabBookRepository = vocabBookRepository
        self.analytics = analytics
    }

    func execute(word: String, meaning: String, partOfSpeech: PartOfSpeech) throws -> Vocab {
        guard let myBook = try vocabBookRepository.readAllBooks(bookType: .myBook).first else {
            throw PersistenceError.entityNotFound
        }

        let vocab = try vocabBookRepository.addVocab(
            bookId: myBook.id,
            word: word,
            meaning: meaning,
            bookType: .myBook,
            level: nil,
            partOfSpeech: partOfSpeech
        )
        analytics.track(.vocabAdded(partOfSpeech: partOfSpeech))
        return vocab
    }
}
