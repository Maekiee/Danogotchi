import SnapKit
import UIKit

/// 돌봄 수치 이름·게이지·값 한 줄 UI
final class CareStatRowView: UIView {
    private let stat: PetCareStat

    private let titleLabel: UILabel = {
        let label = UILabel()
        label.font = UIKitAppFont.label
        label.textColor = UIKitAppColor.textPrimary
        return label
    }()

    private lazy var gaugeView = UIKitCustomProgressView(fillColor: stat.uiColor)
    private let valueLabel: UILabel = {
        let label = UILabel()
        label.font = UIKitAppFont.footnote
        label.textAlignment = .right
        return label
    }()

    init(stat: PetCareStat) {
        self.stat = stat
        super.init(frame: .zero)
        configHierarchy()
        configLayout()
        configView()
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func configHierarchy() {
        [
            titleLabel,
            gaugeView,
            valueLabel
        ].forEach { addSubview($0) }
    }

    private func configLayout() {
        titleLabel.snp.makeConstraints { make in
            make.leading.centerY.equalToSuperview()
            make.width.equalTo(52)
        }

        valueLabel.snp.makeConstraints { make in
            make.trailing.centerY.equalToSuperview()
            make.width.equalTo(32)
        }

        gaugeView.snp.makeConstraints { make in
            make.leading.equalTo(titleLabel.snp.trailing).offset(AppSpacing.space8)
            make.trailing.equalTo(valueLabel.snp.leading).offset(-AppSpacing.space8)
            make.centerY.equalToSuperview()
            make.height.equalTo(12)
            make.verticalEdges.equalToSuperview().inset(AppSpacing.space4)
        }
    }

    private func configView() {
        titleLabel.text = stat.title
        isAccessibilityElement = true
        accessibilityLabel = stat.title
        accessibilityIdentifier = "pet.stat.\(stat.rawValue)"
    }

    func update(value: Double) {
        let isDanger = value <= PetState.dangerThreshold
        let displayValue = Int(value.rounded())

        gaugeView.setProgress(Float(value / PetState.maxStat), animated: true)
        valueLabel.text = "\(displayValue)"
        valueLabel.textColor = isDanger ? UIKitAppColor.error : UIKitAppColor.textSecondary
        accessibilityValue = isDanger ? String(localized: "\(displayValue)퍼센트, 위험") : String(localized: "\(displayValue)퍼센트")
    }
}
