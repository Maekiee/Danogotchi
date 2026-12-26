import Domain
import Foundation

extension PetType {
    public var title: String {
        switch self {
        case .sprout:
            String(localized: "새싹이")
        }
    }
    
    public func sheetName(level: Int) -> String {
        switch self {
        case .sprout:
            "spritesheet\(min(max(0, level), Pet.maxLevel))"
        }
    }

    var eggImageName: String {
        switch self {
        case .sprout:
            "egg_sprout"
        }
    }
}
