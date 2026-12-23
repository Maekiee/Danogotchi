import Foundation

@MainActor
protocol AddVocabUseCase: Sendable {
    /// 직접 입력한 단어를 나의 단어장에 추가
    func execute(word: String, meaning: String, partOfSpeech: PartOfSpeech) throws -> Vocab
}

struct DefaultAddVocabUseCase: AddVocabUseCase {
    let vocabBookRepository: VocabBookRepository
    let analytics: AnalyticsTracking
    let makeID: @Sendable () -> UUID
    let now: @Sendable () -> Date

    func execute(word: String, meaning: String, partOfSpeech: PartOfSpeech) throws -> Vocab {
        guard let myBook = try vocabBookRepository.readAllBooks(bookType: .myBook).first else {
            throw PersistenceError.entityNotFound
        }

        let vocab = Vocab.userAdded(
            id: makeID(), word: word, meaning: meaning, partOfSpeech: partOfSpeech, createAt: now()
        )
        let added = try vocabBookRepository.addVocab(vocab, toBookId: myBook.id)
        analytics.track(.vocabAdded(partOfSpeech: partOfSpeech))
        return added
    }
}
