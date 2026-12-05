import UIKit

extension PetCareStat {
    var color: UIColor {
        switch self {
        case .satiety:
            return AppColor.butter
        case .hydration:
            return AppColor.sky
        case .fun:
            return AppColor.coral
        case .cleanliness:
            return AppColor.sage
        }
    }

    var actionTitle: String {
        switch self {
        case .satiety:
            return String(localized: "밥주기")
        case .hydration:
            return String(localized: "물주기")
        case .fun:
            return String(localized: "놀아주기")
        case .cleanliness:
            return String(localized: "청소하기")
        }
    }
}
