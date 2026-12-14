import SnapKit
import UIKit

final class OnboardingInterestCollectionViewCell: UICollectionViewCell {
    private let icon: UIImageView = {
        let imageView = UIImageView()
        imageView.contentMode = .scaleAspectFit
        imageView.clipsToBounds = true
        return imageView
    }()

    private let titleLabel: UILabel = {
        let label = UILabel()
        label.font = UIKitAppFont.label
        return label
    }()

    override init(frame: CGRect) {
        super.init(frame: frame)

        configHierarchy()
        configLayout()
        configView()
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        contentView.layer.cornerRadius = contentView.bounds.height / 2
    }

    private func configHierarchy() {
        [
            icon,
            titleLabel
        ].forEach { contentView.addSubview($0) }
    }

    private func configLayout() {
        icon.snp.makeConstraints { make in
            make.leading.equalToSuperview().offset(AppSpacing.space12)
            make.centerY.equalToSuperview()
            make.size.equalTo(18)
        }

        titleLabel.snp.makeConstraints { make in
            make.leading.equalTo(icon.snp.trailing).offset(AppSpacing.space4)
            make.trailing.equalToSuperview().offset(-AppSpacing.space12)
            make.centerY.equalToSuperview()
        }
    }

    private func configView() {
        contentView.clipsToBounds = true
        contentView.layer.borderWidth = AppBorder.regular
    }

    func binding(with item: OnboardingInterestItem) {
        accessibilityIdentifier = "interest.cell.\(item.topic.rawValue)"
        icon.image = UIImage(named: item.topic.icon)?
            .withRenderingMode(.alwaysTemplate)
        titleLabel.text = item.topic.title
        setSelected(item.isSelected, topic: item.topic)
    }

    private func setSelected(_ selected: Bool, topic: BookTopic) {
        contentView.backgroundColor = selected ? topic.uiColor : UIKitAppColor.card
        contentView.layer.borderColor = selected
            ? UIKitAppColor.textPrimary.cgColor
            : UIKitAppColor.gray30.cgColor

        let contentColor = selected ? UIKitAppColor.textPrimary : UIKitAppColor.gray60
        icon.tintColor = contentColor
        titleLabel.textColor = contentColor
    }
}
