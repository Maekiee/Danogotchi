import Foundation

/// 주제×레벨 단어장 식별자, 레벨이 없으면 나의 단어장
public struct VocabBookKey: Hashable, Sendable {
    public let topic: BookTopic
    public let level: VocabLevel?

    public init(topic: BookTopic, level: VocabLevel?) {
        self.topic = topic
        self.level = level
    }

    public var id: String {
        guard let level else { return topic.rawValue }
        return "\(topic.rawValue)_\(level.rawValue)"
    }
}
