import UIKit

extension PetCareStat {
    var uiColor: UIColor {
        switch self {
        case .satiety:
            UIKitAppColor.butter
        case .hydration:
            UIKitAppColor.sky
        case .fun:
            UIKitAppColor.coral
        case .cleanliness:
            UIKitAppColor.sage
        }
    }

    var actionTitle: String {
        switch self {
        case .satiety:
            String(localized: "밥주기")
        case .hydration:
            String(localized: "물주기")
        case .fun:
            String(localized: "놀아주기")
        case .cleanliness:
            String(localized: "청소하기")
        }
    }
}
