import Foundation

/// 단어장과 학습중 여부
public struct VocabBookStatus: Hashable, Sendable {
    public let key: VocabBookKey
    public let isActive: Bool

    public init(key: VocabBookKey, isActive: Bool) {
        self.key = key
        self.isActive = isActive
    }
}
