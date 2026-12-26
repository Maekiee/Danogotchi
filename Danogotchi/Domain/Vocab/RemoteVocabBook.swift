import Foundation

/// 서버에서 받을 수 있는 단어장 목록 항목
public struct RemoteVocabBook: Hashable, Sendable {
    let key: VocabBookKey
    let wordCount: Int
    let order: Int

    public init(key: VocabBookKey, wordCount: Int, order: Int) {
        self.key = key
        self.wordCount = wordCount
        self.order = order
    }
}
