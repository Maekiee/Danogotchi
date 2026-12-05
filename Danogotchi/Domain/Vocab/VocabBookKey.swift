import Foundation

/// 주제×레벨 단어장 식별자, 레벨이 없으면 나의 단어장
struct VocabBookKey: Hashable {
    let topic: BookTopic
    let level: VocabLevel?

    var id: String {
        guard let level else { return topic.rawValue }
        return "\(topic.rawValue)_\(level.rawValue)"
    }
}
