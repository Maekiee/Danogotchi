import Foundation

struct VocabBook: Hashable {
    let id: UUID
    let title: String
    let bookType: BookTopic
    let level: VocabLevel?
    let vocabList: [Vocab]
    let isActive: Bool
    let createAt: Date

    var key: VocabBookKey { VocabBookKey(topic: bookType, level: level) }
}

extension Array where Element == VocabBook {
    var learningVocabs: [Vocab] {
        let vocabs = filter(\.isActive).flatMap(\.vocabList)
        let ids = Set(vocabs.map(\.id))
        var seen = Set<UUID>()
        return vocabs.filter { vocab in
            (vocab.sourceWordId.map { !ids.contains($0) } ?? true) && seen.insert(vocab.id).inserted
        }
    }
}
