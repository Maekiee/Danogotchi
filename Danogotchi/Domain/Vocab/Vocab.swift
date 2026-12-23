import Foundation

struct Vocab: Hashable, Identifiable {
    let id: UUID
    let word: String
    let meaning: String
    let bookType: BookTopic
    let level: VocabLevel?
    let partOfSpeech: PartOfSpeech?
    let sourceWordId: UUID?
    let createAt: Date
    var originalTopic: String?

    var studyTopic: String? {
        bookType == .myBook ? originalTopic : bookType.rawValue
    }

    var isSaveable: Bool { bookType != .myBook }
    var isEditable: Bool { sourceWordId == nil }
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
