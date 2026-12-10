import UIKit

final class PrimaryFillButton: UIButton {
    init(title: String) {
        super.init(frame: .zero)
        var config = UIButton.Configuration.filled()
        config.title = title
        config.titleAlignment = .center
        config.baseBackgroundColor = AppColor.inverse
        config.baseForegroundColor = AppColor.onInverse
        config.background.cornerRadius = AppRadius.radius20
        configuration = config

        configuration?.titleTextAttributesTransformer =
            UIConfigurationTextAttributesTransformer { incoming in
                var outgoing = incoming
                outgoing.font = AppFont.title3
                return outgoing
            }

        configurationUpdateHandler = { button in
            let isEnabled = button.state != .disabled
            button.configuration?.baseBackgroundColor = isEnabled ? AppColor.inverse : AppColor.gray30
            button.configuration?.baseForegroundColor = isEnabled ? AppColor.onInverse : AppColor.gray45
        }
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}
