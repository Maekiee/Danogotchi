import Foundation

/// 단어를 읽지 않는 단어장 정보
public struct VocabBookSummary: Sendable {
    let id: UUID
    let key: VocabBookKey
    let isActive: Bool

    public init(id: UUID, key: VocabBookKey, isActive: Bool) {
        self.id = id
        self.key = key
        self.isActive = isActive
    }
}
