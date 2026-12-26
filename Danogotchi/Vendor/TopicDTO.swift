import Domain
import Foundation

/// Firestore `topics/{topic}_{level}` 문서
struct TopicDTO: Decodable {
    let topic: String
    let level: String
    let order: Int
    let wordCount: Int

    /// 도메인 변환, 앱이 모르는 주제·레벨이면 nil
    func toDomain() -> RemoteVocabBook? {
        guard let topic = BookTopic(rawValue: topic), topic != .myBook,
              let level = VocabLevel(rawValue: level) else { return nil }
        return RemoteVocabBook(key: VocabBookKey(topic: topic, level: level), wordCount: wordCount, order: order)
    }
}
