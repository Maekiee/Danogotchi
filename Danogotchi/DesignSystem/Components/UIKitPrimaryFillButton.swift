import UIKit

final class UIKitPrimaryFillButton: UIButton {
    init(title: String) {
        super.init(frame: .zero)
        var config = UIButton.Configuration.filled()
        config.title = title
        config.titleAlignment = .center
        config.baseBackgroundColor = UIKitAppColor.inverse
        config.baseForegroundColor = UIKitAppColor.onInverse
        config.background.cornerRadius = AppRadius.radius20
        configuration = config

        configuration?.titleTextAttributesTransformer =
            UIConfigurationTextAttributesTransformer { incoming in
                var outgoing = incoming
                outgoing.font = UIKitAppFont.title3
                return outgoing
            }

        configurationUpdateHandler = { button in
            let isEnabled = button.state != .disabled
            button.configuration?.baseBackgroundColor = isEnabled ? UIKitAppColor.inverse : UIKitAppColor.gray30
            button.configuration?.baseForegroundColor = isEnabled ? UIKitAppColor.onInverse : UIKitAppColor.gray45
        }
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}
