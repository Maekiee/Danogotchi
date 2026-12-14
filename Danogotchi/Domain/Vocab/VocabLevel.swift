import Foundation

enum VocabLevel: String, CaseIterable {
    case a1 = "A1"
    case a2 = "A2"
    case b1 = "B1"
    case b2 = "B2"
    case c1 = "C1"
    case c2 = "C2"

    var title: String {
        switch self {
        case .a1:
            "Beginner"
        case .a2:
            "Elementary"
        case .b1:
            "Intermediate"
        case .b2:
            "Upper Intermediate"
        case .c1:
            "Advanced"
        case .c2:
            "Fluent"
        }
    }
}
