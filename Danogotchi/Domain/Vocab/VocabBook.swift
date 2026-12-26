import Foundation

public struct VocabBook: Hashable, Sendable {
    let id: UUID
    let title: String
    let bookType: BookTopic
    let level: VocabLevel?
    let vocabList: [Vocab]
    let isActive: Bool
    let createAt: Date

    public init(id: UUID, title: String, bookType: BookTopic, level: VocabLevel?, vocabList: [Vocab], isActive: Bool, createAt: Date) {
        self.id = id
        self.title = title
        self.bookType = bookType
        self.level = level
        self.vocabList = vocabList
        self.isActive = isActive
        self.createAt = createAt
    }

    var key: VocabBookKey { VocabBookKey(topic: bookType, level: level) }
}

extension [VocabBook] {
    var learningVocabs: [Vocab] {
        let vocabs = filter(\.isActive).flatMap(\.vocabList)
        let ids = Set(vocabs.map(\.id))
        var seen = Set<UUID>()
        return vocabs.filter { vocab in
            (vocab.sourceWordId.map { !ids.contains($0) } ?? true) && seen.insert(vocab.id).inserted
        }
    }
}
