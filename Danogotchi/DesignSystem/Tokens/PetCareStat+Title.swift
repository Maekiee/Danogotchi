import Domain
import Foundation

extension PetCareStat {
    public var title: String {
        switch self {
        case .satiety:
            String(localized: "포만감")
        case .hydration:
            String(localized: "갈증")
        case .fun:
            String(localized: "즐거움")
        case .cleanliness:
            String(localized: "청결")
        }
    }
}
