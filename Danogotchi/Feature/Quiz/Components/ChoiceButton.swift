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
            backgroundColor = AppColor.surface
            setTitleColor(AppColor.textPrimary, for: .normal)
        case .correct:
            backgroundColor = AppColor.appGreen
            setTitleColor(.white, for: .normal)
        case .wrong:
            backgroundColor = AppColor.appRed
            setTitleColor(.white, for: .normal)
        }
    }

    private func configure() {
        titleLabel?.font = AppFont.title2
        applyBorder(width: AppBorder.regular, color: AppColor.outline, radius: AppRadius.radius20)
    }
}
