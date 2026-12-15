import UIKit

/// 앱의 모든 창에 화면 모드 적용, 나중에 보이는 창에도 적용
final class WindowAppearanceApplier: AppearanceApplying {
    private var style: UIUserInterfaceStyle = .unspecified
    private var observer: NSObjectProtocol?

    init() {
        observer = NotificationCenter.default.addObserver(
            forName: UIWindow.didBecomeVisibleNotification, object: nil, queue: nil
        ) { [weak self] notification in
            guard let self, let window = notification.object as? UIWindow else { return }
            window.overrideUserInterfaceStyle = style
        }
    }

    deinit {
        if let observer { NotificationCenter.default.removeObserver(observer) }
    }

    func apply(_ mode: AppearanceMode) {
        style = mode.userInterfaceStyle
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .forEach { $0.overrideUserInterfaceStyle = style }
    }
}
