import Domain
import Foundation

extension VocabEntity {
    func toDomain() -> Vocab {
        guard let id,
              let word,
              let meaning,
              let bookTypeRawValue = bookType,
              let bookType = BookTopic(rawValue: bookTypeRawValue),
              let createAt else { preconditionFailure("VocabEntity required property is nil") }
        return Vocab(
            id: id,
            word: word,
            meaning: meaning,
            bookType: bookType,
            level: level.flatMap(VocabLevel.init(rawValue:)),
            partOfSpeech: partOfSpeech.flatMap(PartOfSpeech.init(rawValue:)),
            sourceWordId: sourceWordId,
            createAt: createAt,
            originalTopic: originalTopic
        )
    }

    func apply(_ vocab: Vocab) {
        id = vocab.id
        word = vocab.word
        meaning = vocab.meaning
        bookType = vocab.bookType.rawValue
        level = vocab.level?.rawValue
        partOfSpeech = vocab.partOfSpeech?.rawValue
        sourceWordId = vocab.sourceWordId
        originalTopic = vocab.originalTopic
        createAt = vocab.createAt
    }
}
