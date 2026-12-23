import Foundation

/// 단어장과 학습중 여부
struct VocabBookStatus: Hashable {
    let key: VocabBookKey
    let isActive: Bool
}
