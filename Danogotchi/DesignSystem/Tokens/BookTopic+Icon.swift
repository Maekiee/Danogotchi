import Domain
import Foundation

extension BookTopic {
    var icon: String {
        switch self {
        case .myBook:
            "book"
        case .travel:
            "travel"
        case .emotion:
            "emotional"
        case .life:
            "life"
        case .business:
            "business"
        }
    }
}
