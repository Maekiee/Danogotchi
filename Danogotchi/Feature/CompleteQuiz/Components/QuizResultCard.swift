import SnapKit
import UIKit

/// 점수·정답/오답 개수·획득 경험치 요약 카드
final class QuizResultCard: UIView {
    // MARK: - UI 프로퍼티

    private let containerView: UIView = {
        let view = UIView()
        view.backgroundColor = UIKitAppColor.surface
        view.applyBorder(width: AppBorder.regular, color: UIKitAppColor.outline, radius: 30)
        return view
    }()

    private let scoreLabel: UILabel = {
        let label = UILabel()
        label.font = UIKitAppFont.largeDisplay
        label.textColor = UIKitAppColor.textPrimary
        label.textAlignment = .center
        return label
    }()

    private let summaryLabel: UILabel = {
        let label = UILabel()
        label.font = UIKitAppFont.label
        label.textColor = UIKitAppColor.textSecondary
        label.textAlignment = .center
        return label
    }()

    private let horizontalDivider = QuizResultCard.makeDivider()
    private let verticalDivider = QuizResultCard.makeDivider()
    private let experienceDivider = QuizResultCard.makeDivider()

    private let correctItem = CountItem(caption: String(localized: "정답"), dotColor: UIKitAppColor.appGreen)
    private let incorrectItem = CountItem(caption: String(localized: "오답"), dotColor: UIKitAppColor.appRed)
    private let experienceItem = CountItem(caption: String(localized: "획득 경험치"), dotColor: UIKitAppColor.butter)

    // MARK: - Public Properties

    var scoreText: String? {
        get { scoreLabel.text }
        set { scoreLabel.text = newValue }
    }

    var summaryText: String? {
        get { summaryLabel.text }
        set { summaryLabel.text = newValue }
    }

    var correctText: String? {
        get { correctItem.countText }
        set { correctItem.countText = newValue }
    }

    var incorrectText: String? {
        get { incorrectItem.countText }
        set { incorrectItem.countText = newValue }
    }

    var experienceText: String? {
        get { experienceItem.countText }
        set { experienceItem.countText = newValue }
    }

    // MARK: - Initialization

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupHierarchy()
        setupLayout()
        setupView()
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Setup

    private func setupHierarchy() {
        addSubview(containerView)
        [
            scoreLabel,
            summaryLabel,
            horizontalDivider,
            verticalDivider,
            correctItem,
            incorrectItem,
            experienceDivider,
            experienceItem
        ].forEach { containerView.addSubview($0) }
    }

    private func setupLayout() {
        containerView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }

        scoreLabel.snp.makeConstraints { make in
            make.top.equalToSuperview().offset(AppSpacing.space32)
            make.centerX.equalToSuperview()
        }

        summaryLabel.snp.makeConstraints { make in
            make.top.equalTo(scoreLabel.snp.bottom).offset(AppSpacing.space8)
            make.centerX.equalToSuperview()
        }

        layoutRow(divider: horizontalDivider, verticalDivider: verticalDivider,
                  left: correctItem, right: incorrectItem,
                  below: summaryLabel, topSpacing: AppSpacing.space24)

        experienceDivider.snp.makeConstraints { make in
            make.top.equalTo(correctItem.snp.bottom).offset(AppSpacing.space20)
            make.horizontalEdges.equalToSuperview().inset(AppSpacing.space24)
            make.height.equalTo(AppBorder.thin)
        }

        experienceItem.snp.makeConstraints { make in
            make.top.equalTo(experienceDivider.snp.bottom).offset(AppSpacing.space20)
            make.centerX.equalToSuperview()
            make.bottom.equalToSuperview().offset(-AppSpacing.space32)
        }
    }

    /// 좌우 2열 항목과 세로 구분선 배치
    private func layoutRow(
        divider: UIView,
        verticalDivider: UIView,
        left: UIView,
        right: UIView,
        below: UIView,
        topSpacing: CGFloat
    ) {
        divider.snp.makeConstraints { make in
            make.top.equalTo(below.snp.bottom).offset(topSpacing)
            make.horizontalEdges.equalToSuperview().inset(AppSpacing.space24)
            make.height.equalTo(AppBorder.thin)
        }

        left.snp.makeConstraints { make in
            make.top.equalTo(divider.snp.bottom).offset(AppSpacing.space20)
            make.leading.equalToSuperview().offset(AppSpacing.space24)
            make.trailing.equalTo(verticalDivider.snp.leading).offset(-AppSpacing.space16)
        }

        right.snp.makeConstraints { make in
            make.top.bottom.equalTo(left)
            make.leading.equalTo(verticalDivider.snp.trailing).offset(AppSpacing.space16)
            make.trailing.equalToSuperview().offset(-AppSpacing.space24)
        }

        verticalDivider.snp.makeConstraints { make in
            make.centerX.equalToSuperview()
            make.centerY.equalTo(left)
            make.width.equalTo(AppBorder.thin)
            make.height.equalTo(40)
        }
    }

    private func setupView() {
        backgroundColor = .clear
    }

    private static func makeDivider() -> UIView {
        let view = UIView()
        view.backgroundColor = UIKitAppColor.outline.withAlphaComponent(0.12)
        return view
    }
}

// MARK: - 정답 / 오답 개수 항목

private final class CountItem: UIView {
    private let dot: UIView = {
        let view = UIView()
        view.layer.cornerRadius = 4
        return view
    }()

    private let captionLabel: UILabel = {
        let label = UILabel()
        label.font = UIKitAppFont.footnote
        label.textColor = UIKitAppColor.textSecondary
        return label
    }()

    private let countLabel: UILabel = {
        let label = UILabel()
        label.font = UIKitAppFont.title2
        label.textColor = UIKitAppColor.textPrimary
        label.textAlignment = .center
        return label
    }()

    private lazy var captionStackView: UIStackView = {
        let stack = UIStackView(arrangedSubviews: [dot, captionLabel])
        stack.axis = .horizontal
        stack.spacing = AppSpacing.space4
        stack.alignment = .center
        return stack
    }()

    var countText: String? {
        get { countLabel.text }
        set { countLabel.text = newValue }
    }

    init(caption: String, dotColor: UIColor) {
        super.init(frame: .zero)
        captionLabel.text = caption
        dot.backgroundColor = dotColor
        setupHierarchy()
        setupLayout()
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupHierarchy() {
        [captionStackView, countLabel].forEach { addSubview($0) }
    }

    private func setupLayout() {
        dot.snp.makeConstraints { make in
            make.size.equalTo(8)
        }

        captionStackView.snp.makeConstraints { make in
            make.top.equalToSuperview()
            make.centerX.equalToSuperview()
        }

        countLabel.snp.makeConstraints { make in
            make.top.equalTo(captionStackView.snp.bottom).offset(AppSpacing.space4)
            make.horizontalEdges.bottom.equalToSuperview()
        }
    }
}
