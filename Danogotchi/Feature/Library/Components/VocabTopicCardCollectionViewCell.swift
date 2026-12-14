import RxCocoa
import RxSwift
import SnapKit
import UIKit

final class VocabTopicCardCollectionViewCell: UICollectionViewCell {
    var disposeBag = DisposeBag()
    
    var buttonTap: ControlEvent<Void> {
        button.rx.tap
    }
    
    private let textLabel: UILabel = {
        let label = UILabel()
        label.textColor = UIKitAppColor.textPrimary
        label.font = UIKitAppFont.largeDisplay
        return label
    }()

    private let icon: UIImageView = {
        let imageView = UIImageView()
        imageView.contentMode = .scaleAspectFit
        imageView.clipsToBounds = true
        imageView.tintColor = UIKitAppColor.textPrimary
        return imageView
    }()

    private let button: UIButton = {
        var config = UIButton.Configuration.plain()
        config.image = UIImage(
            systemName: "arrow.right",
            withConfiguration: UIImage.SymbolConfiguration(
                pointSize: 11, weight: .medium
            )
        )
        
        config.baseForegroundColor = UIKitAppColor.textPrimary
        config.cornerStyle = .capsule
        config.background.backgroundColor = .clear
        config.background.strokeColor = UIKitAppColor.textPrimary
        config.background.strokeWidth = 2
        
        let button = UIButton(configuration: config)
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()

    private let activeIcon: UIImageView = {
        let imageView = UIImageView()
        imageView.image = UIImage(
            systemName: "checkmark.circle.fill",
            withConfiguration: UIImage.SymbolConfiguration(
                pointSize: 22, weight: .semibold
            )
        )
        imageView.tintColor = UIKitAppColor.textPrimary
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()
    
    override func prepareForReuse() {
        super.prepareForReuse()
        disposeBag = DisposeBag()
    }
    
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
    
    private func configHierarchy() {
        [
            textLabel,
            icon,
            button,
            activeIcon
        ].forEach { contentView.addSubview($0) }
    }
    
    private func configLayout() {
        textLabel.snp.makeConstraints { make in
            make.bottom.equalToSuperview().offset(-AppSpacing.space16)
            make.leading.equalToSuperview().offset(AppSpacing.space16)
        }
        
        icon.snp.makeConstraints { make in
            make.top.equalToSuperview().offset(AppSpacing.space16)
            make.leading.equalToSuperview().offset(AppSpacing.space16)
        }
        
        button.snp.makeConstraints { make in
            make.top.equalToSuperview().offset(AppSpacing.space16)
            make.trailing.equalToSuperview().offset(-AppSpacing.space16)
            make.size.equalTo(40)
        }

        activeIcon.snp.makeConstraints { make in
            make.leading.equalTo(textLabel.snp.trailing).offset(AppSpacing.space8)
            make.centerY.equalTo(textLabel)
        }
    }
    
    private func configView() {
        layer.cornerRadius = AppRadius.radius20
        layer.masksToBounds = true
    }
    
    func binding(with item: VocabBookCardInfo) {
        icon.image = UIImage(named: item.key.topic.icon)?
            .withRenderingMode(.alwaysTemplate)
        textLabel.text = item.key.topic.title
        backgroundColor = item.key.topic.uiColor
        activeIcon.isHidden = !item.isActive
        button.accessibilityIdentifier = "library.book.\(item.key.id)"
        button.accessibilityLabel = item.key.topic.title
        button.accessibilityValue = item.isActive ? String(localized: "학습중") : nil
    }
}
