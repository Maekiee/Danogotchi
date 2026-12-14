import UIKit

/// 4지선다 답안 버튼, 정답 공개 시 correct·wrong으로 전환
final class ChoiceButton: UIButton {
    enum Style {
        case idle
        case correct
        case wrong
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        configure()
        apply(.idle)
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func apply(_ style: Style) {
        switch style {
        case .idle:
            backgroundColor = UIKitAppColor.surface
            setTitleColor(UIKitAppColor.textPrimary, for: .normal)
        case .correct:
            backgroundColor = UIKitAppColor.appGreen
            setTitleColor(.white, for: .normal)
        case .wrong:
            backgroundColor = UIKitAppColor.appRed
            setTitleColor(.white, for: .normal)
        }
    }

    private func configure() {
        titleLabel?.font = UIKitAppFont.title2
        applyBorder(width: AppBorder.regular, color: UIKitAppColor.outline, radius: AppRadius.radius20)
    }
}
