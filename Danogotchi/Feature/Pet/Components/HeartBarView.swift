import SnapKit
import UIKit

final class HeartBarView: UIView {
    private static let slotSize: CGFloat = 20

    private let stackView: UIStackView = {
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.spacing = AppSpacing.space2
        return stack
    }()

    private var clipWidthConstraints: [Constraint] = []

    init() {
        super.init(frame: .zero)
        configHierarchy()
        configLayout()
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func configHierarchy() {
        addSubview(stackView)
        for _ in 0..<PetState.heartCount {
            stackView.addArrangedSubview(makeSlot())
        }
    }

    private func configLayout() {
        stackView.snp.makeConstraints { make in
            make.leading.top.bottom.equalToSuperview()
        }
    }

    private func makeSlot() -> UIView {
        let slot = UIView()
        slot.snp.makeConstraints { make in
            make.size.equalTo(Self.slotSize)
        }

        let emptyImage = UIImageView(image: UIImage(systemName: "heart.fill"))
        emptyImage.tintColor = UIKitAppColor.gray30
        slot.addSubview(emptyImage)
        emptyImage.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }

        let clipView = UIView()
        clipView.clipsToBounds = true
        slot.addSubview(clipView)
        clipView.snp.makeConstraints { make in
            make.leading.top.bottom.equalToSuperview()
            clipWidthConstraints.append(make.width.equalTo(0).constraint)
        }

        let fillImage = UIImageView(image: UIImage(systemName: "heart.fill"))
        fillImage.tintColor = UIKitAppColor.error
        clipView.addSubview(fillImage)
        fillImage.snp.makeConstraints { make in
            make.leading.top.equalToSuperview()
            make.size.equalTo(Self.slotSize)
        }

        return slot
    }

    func setHearts(_ fills: [PetHeartFill]) {
        for (index, constraint) in clipWidthConstraints.enumerated() {
            let ratio = index < fills.count ? fills[index].widthRatio : 0
            constraint.update(offset: Self.slotSize * ratio)
        }
    }
}

private extension PetHeartFill {
    var widthRatio: CGFloat {
        switch self {
        case .empty: 0
        case .oneThird: 1.0 / 3
        case .half: 1.0 / 2
        case .twoThirds: 2.0 / 3
        case .full: 1
        }
    }
}
