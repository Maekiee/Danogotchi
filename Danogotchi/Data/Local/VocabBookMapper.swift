import Domain
import Foundation

extension VocabBookEntity {
    func toDomain() -> VocabBook {
        guard let id,
              let title,
              let bookTypeRawValue = bookType,
              let bookType = BookTopic(rawValue: bookTypeRawValue),
              let createAt else { preconditionFailure("VocabBookEntity required property is nil") }

        let vocabList = (vocabs?.allObjects as? [VocabEntity] ?? [])
            .map { $0.toDomain() }
            .sorted { $0.createAt < $1.createAt }

        return VocabBook(
            id: id,
            title: title,
            bookType: bookType,
            level: level.flatMap(VocabLevel.init(rawValue:)),
            vocabList: vocabList,
            isActive: isActive,
            createAt: createAt
        )
    }

    /// 단어를 읽지 않는 단어장 요약 변환
    func toSummary() -> VocabBookSummary {
        guard let id,
              let bookTypeRawValue = bookType,
              let bookType = BookTopic(rawValue: bookTypeRawValue) else { preconditionFailure("VocabBookEntity required property is nil") }

        return VocabBookSummary(
            id: id,
            key: VocabBookKey(topic: bookType, level: level.flatMap(VocabLevel.init(rawValue:))),
            isActive: isActive
        )
    }
}
