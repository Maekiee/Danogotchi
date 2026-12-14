import OSLog
import Toast
import UIKit

class BaseViewController: UIViewController, UIConfigurationLayout, ToastPresentable {
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIKitAppColor.background
        AppLogger.lifecycle.debug("✅ Init: \(String(describing: type(of: self)), privacy: .public) ✅")
    }

    /// 화면 breadcrumb 기록, override 시 super 호출 필수
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        CrashReporter.screenDidAppear(String(describing: type(of: self)))
    }

    deinit {
        AppLogger.lifecycle.debug("☑️ Deinit 해제: \(String(describing: type(of: self)), privacy: .public) ☑️")
    }
    
    func configHierarchy() {}
    func configLayout() {}
    func configView() {}
}

extension ToastPresentable where Self: UIViewController {
    func showToast(_ message: String, duration: ToastDuration = .short) {
        var style = ToastStyle()
        style.backgroundColor = .black.withAlphaComponent(0.8)
        style.messageColor = .white
        style.messageFont = UIKitAppFont.footnote
        style.cornerRadius = AppRadius.radius8
        style.verticalPadding = AppSpacing.space12
        style.horizontalPadding = AppSpacing.space16
        
        view.makeToast(
            message,
            duration: duration.timeInterval,
            position: .center,
            style: style
        )
    }
}
