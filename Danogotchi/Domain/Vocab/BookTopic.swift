import Foundation

/// 단어장 주제, title은 단어장과 함께 저장하는 제목이라 Domain에 둠
public enum BookTopic: String, CaseIterable, Hashable, Sendable {
    case myBook
    case travel
    case emotion
    case life
    case business

    public var title: String {
        switch self {
        case .myBook:
            "My Vocabulary"
        case .travel:
            "Travel"
        case .emotion:
            "Emotion"
        case .life:
            "Life"
        case .business:
            "Business"
        }
    }
}
