import UIKit

final class CompleteActionButton: UIButton {
    enum Style {
        case primary
        case secondary
        case text
    }

    init(style: Style, title: String) {
        super.init(frame: .zero)
        setTitle(title, for: .normal)
        configure(style)
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func configure(_ style: Style) {
        switch style {
        case .primary:
            titleLabel?.font = UIKitAppFont.bodyEmphasis
            backgroundColor = UIKitAppColor.inverse
            setTitleColor(UIKitAppColor.onInverse, for: .normal)
            applyOutline()
        case .secondary:
            titleLabel?.font = UIKitAppFont.bodyEmphasis
            backgroundColor = UIKitAppColor.surface
            setTitleColor(UIKitAppColor.textPrimary, for: .normal)
            applyOutline()
        case .text:
            titleLabel?.font = UIKitAppFont.label
            setTitleColor(UIKitAppColor.textPrimary, for: .normal)
        }
    }

    private func applyOutline() {
        applyBorder(width: AppBorder.regular, color: UIKitAppColor.outline, radius: AppRadius.radius20)
    }
}
