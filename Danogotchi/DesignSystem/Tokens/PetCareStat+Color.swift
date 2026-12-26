import Domain
import SwiftUI

extension PetCareStat {
    public var color: Color {
        switch self {
        case .satiety:
            AppColor.butter
        case .hydration:
            AppColor.sky
        case .fun:
            AppColor.coral
        case .cleanliness:
            AppColor.sage
        }
    }

    public var actionTitle: String {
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
