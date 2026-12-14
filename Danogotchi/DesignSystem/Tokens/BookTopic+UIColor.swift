import UIKit

extension BookTopic {
    var uiColor: UIColor {
        switch self {
        case .myBook:
            UIKitAppColor.lavender
        case .travel:
            UIKitAppColor.sky
        case .emotion:
            UIKitAppColor.coral
        case .life:
            UIKitAppColor.butter
        case .business:
            UIKitAppColor.sage
        }
    }
}
