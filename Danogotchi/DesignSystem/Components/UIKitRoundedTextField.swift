import UIKit

final class UIKitRoundedTextField: UITextField {
    init(placeholder: String) {
        super.init(frame: .zero)

        borderStyle = .none
        backgroundColor = UIKitAppColor.card
        layer.cornerRadius = AppRadius.radius20
        layer.borderWidth = AppBorder.thin
        layer.borderColor = UIKitAppColor.gray30.cgColor
        clipsToBounds = true
        font = UIKitAppFont.title2

        textColor = UIKitAppColor.textPrimary
        attributedPlaceholder = NSAttributedString(
            string: placeholder,
            attributes: [
                .font: UIKitAppFont.title2,
                .foregroundColor: UIKitAppColor.gray45
            ]
        )
        autocapitalizationType = .none
        autocorrectionType = .no

        let paddingFrame = CGRect(x: 0, y: 0, width: AppSpacing.space20, height: 0)
        leftView = UIView(frame: paddingFrame)
        leftViewMode = .always
        rightView = UIView(frame: paddingFrame)
        rightViewMode = .always
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}
