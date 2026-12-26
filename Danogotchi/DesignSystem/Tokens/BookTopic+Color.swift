import Domain
import SwiftUI

extension BookTopic {
    public var color: Color {
        switch self {
        case .myBook:
            AppColor.lavender
        case .travel:
            AppColor.sky
        case .emotion:
            AppColor.coral
        case .life:
            AppColor.butter
        case .business:
            AppColor.sage
        }
    }
}
