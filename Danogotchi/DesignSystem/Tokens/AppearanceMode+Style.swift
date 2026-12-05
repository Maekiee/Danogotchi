import UIKit

extension AppearanceMode {
    var userInterfaceStyle: UIUserInterfaceStyle {
        switch self {
        case .system: return .unspecified
        case .light: return .light
        case .dark: return .dark
        }
    }

    var icon: UIImage? {
        let name: String
        switch self {
        case .system: name = "circle.lefthalf.filled"
        case .light: name = "sun.max"
        case .dark: name = "moon"
        }
        let image = UIImage(systemName: name)
        image?.accessibilityLabel = title
        return image
    }

    var title: String {
        switch self {
        case .system: return String(localized: "시스템")
        case .light: return String(localized: "라이트")
        case .dark: return String(localized: "다크")
        }
    }
}
