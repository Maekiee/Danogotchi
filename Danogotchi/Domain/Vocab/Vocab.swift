import Foundation

public struct Vocab: Hashable, Identifiable, Sendable {
    public let id: UUID
    public let word: String
    public let meaning: String
    public let bookType: BookTopic
    public let level: VocabLevel?
    public let partOfSpeech: PartOfSpeech?
    public let sourceWordId: UUID?
    public let createAt: Date
    public var originalTopic: String?

    public init(
        id: UUID,
        word: String,
        meaning: String,
        bookType: BookTopic,
        level: VocabLevel?,
        partOfSpeech: PartOfSpeech?,
        sourceWordId: UUID?,
        createAt: Date,
        originalTopic: String? = nil
    ) {
        self.id = id
        self.word = word
        self.meaning = meaning
        self.bookType = bookType
        self.level = level
        self.partOfSpeech = partOfSpeech
        self.sourceWordId = sourceWordId
        self.createAt = createAt
        self.originalTopic = originalTopic
    }

    var studyTopic: String? {
        bookType == .myBook ? originalTopic : bookType.rawValue
    }

    public var isSaveable: Bool { bookType != .myBook }
    public var isEditable: Bool { sourceWordId == nil }
}

extension Vocab {
    /// 나의 단어장에 직접 추가하는 단어
    static func userAdded(
        id: UUID, word: String, meaning: String, partOfSpeech: PartOfSpeech, createAt: Date
    ) -> Vocab {
        Vocab(
            id: id, word: word, meaning: meaning, bookType: .myBook, level: nil,
            partOfSpeech: partOfSpeech, sourceWordId: nil, createAt: createAt
        )
    }

    /// 추천 단어의 나의 단어장 복사본, 원본 id와 주제 유지
    func copiedToMyBook(id: UUID, createAt: Date) -> Vocab {
        Vocab(
            id: id, word: word, meaning: meaning, bookType: .myBook, level: level,
            partOfSpeech: partOfSpeech, sourceWordId: self.id, createAt: createAt, originalTopic: studyTopic
        )
    }
}
