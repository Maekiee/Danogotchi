import Domain
import Foundation

extension PetMood {
    public var title: String {
        switch self {
        case .happy:
            String(localized: "행복함")
        case .satisfied:
            String(localized: "만족함")
        case .hungry:
            String(localized: "배고픔")
        case .thirsty:
            String(localized: "목마름")
        case .bored:
            String(localized: "심심함")
        case .unpleasant:
            String(localized: "불쾌함")
        case .refreshed:
            String(localized: "상쾌함")
        case .sad:
            String(localized: "슬픔")
        case .depressed:
            String(localized: "우울함")
        }
    }
}
