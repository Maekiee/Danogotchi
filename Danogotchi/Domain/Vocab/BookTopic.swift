import Foundation

enum BookTopic: String, CaseIterable, Hashable {
    case myBook
    case travel
    case emotion
    case life
    case business

    var title: String {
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
