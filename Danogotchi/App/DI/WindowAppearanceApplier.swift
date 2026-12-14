import UIKit

/// 앱 창에 화면 모드 적용
final class WindowAppearanceApplier: AppearanceApplying {
    private weak var window: UIWindow?

    init(window: UIWindow) {
        self.window = window
    }

    func apply(_ mode: AppearanceMode) {
        window?.overrideUserInterfaceStyle = mode.userInterfaceStyle
    }
}
