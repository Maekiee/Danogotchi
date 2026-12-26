import Domain
import Foundation

extension VocabStats.Order {
    public var title: String {
        switch self {
        case .highAccuracy: String(localized: "정답률 높은순")
        case .lowAccuracy: String(localized: "정답률 낮은순")
        }
    }
}
