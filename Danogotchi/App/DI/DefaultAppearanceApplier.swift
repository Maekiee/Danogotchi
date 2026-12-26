import Domain
import UIKit

/// 앱의 모든 창에 화면 모드 적용, 나중에 보이는 창에도 적용
final class DefaultAppearanceApplier: NSObject, AppearanceApplying {
    private var style: UIUserInterfaceStyle = .unspecified

    override init() {
        super.init()
        NotificationCenter.default.addObserver(
            self, selector: #selector(windowDidBecomeVisible), name: UIWindow.didBecomeVisibleNotification, object: nil
        )
    }

    func apply(_ mode: AppearanceMode) {
        style = mode.userInterfaceStyle
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .forEach { $0.overrideUserInterfaceStyle = style }
    }

    /// 첫 그리기 전에 적용되도록 알림을 받은 자리에서 바로 처리
    @objc private func windowDidBecomeVisible(_ notification: Notification) {
        (notification.object as? UIWindow)?.overrideUserInterfaceStyle = style
    }
}

extension AppearanceMode {
    fileprivate var userInterfaceStyle: UIUserInterfaceStyle {
        switch self {
        case .system: .unspecified
        case .light: .light
        case .dark: .dark
        }
    }
}
