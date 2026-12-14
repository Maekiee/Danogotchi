import RxCocoa
import RxSwift
import SnapKit
import UIKit

protocol PetViewControllerDelegate: AnyObject {
    func petDidTapClose()
}

final class PetViewController: BaseViewController {
    private let disposeBag = DisposeBag()
    private let viewModel: PetViewModel
    weak var delegate: PetViewControllerDelegate?

    private let reviveConfirmed = PublishRelay<Void>()

    // MARK: - UI 프로퍼티

    private let scrollView: UIScrollView = {
        let view = UIScrollView()
        view.showsVerticalScrollIndicator = false
        return view
    }()

    private let contentStackView: UIStackView = {
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = AppSpacing.space20
        stack.alignment = .fill
        return stack
    }()

    private let weatherBackgroundView = UIKitWeatherSpriteView()
    private let petContainerView = UIView()
    private let petSpriteView = UIKitPetSpriteView()
    private let nameLabel: UILabel = {
        let label = UILabel()
        label.font = UIKitAppFont.title1
        label.textColor = UIKitAppColor.textPrimary
        label.textAlignment = .center
        label.accessibilityIdentifier = "pet.name"
        return label
    }()

    private let moodLabel: UILabel = {
        let label = UILabel()
        label.font = UIKitAppFont.headline
        label.textColor = UIKitAppColor.textSecondary
        label.textAlignment = .left
        label.numberOfLines = 0
        label.accessibilityIdentifier = "pet.mood"
        return label
    }()

    private let heartBarView = HeartBarView()
    private let levelLabel: UILabel = {
        let label = UILabel()
        label.font = UIKitAppFont.bodyEmphasis
        label.textColor = UIKitAppColor.textPrimary
        return label
    }()

    private let experiencePercentLabel: UILabel = {
        let label = UILabel()
        label.font = UIKitAppFont.footnote
        label.textColor = UIKitAppColor.textSecondary
        label.textAlignment = .right
        return label
    }()

    private let experienceGaugeView = UIKitCustomProgressView()
    private lazy var careRowViews = PetCareStat.allCases.map { CareStatRowView(stat: $0) }
    private let dangerLabel: UILabel = {
        let label = UILabel()
        label.font = UIKitAppFont.footnote
        label.textColor = UIKitAppColor.error
        label.numberOfLines = 0
        label.textAlignment = .center
        return label
    }()

    private lazy var careButtons = PetCareStat.allCases.map { stat in
        let button = UIKitPrimaryFillButton(title: stat.actionTitle)
        button.accessibilityIdentifier = "pet.care.\(stat.rawValue)"
        return (stat: stat, button: button)
    }

    private let levelUpButton = UIKitPrimaryFillButton(title: String(localized: "레벨업"))
    private let reviveButton = UIKitPrimaryFillButton(title: String(localized: "부활"))
    private let debugLevelDownButton = UIKitPrimaryFillButton(title: "Lv -1")
    private let debugLevelUpButton = UIKitPrimaryFillButton(title: "Lv +1")
    private let debugLevelSpacer = UIView()

    init(viewModel: PetViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    @MainActor
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        configHierarchy()
        configLayout()
        configView()

        bind()
    }

    override func configHierarchy() {
        view.addSubview(scrollView)
        scrollView.addSubview(weatherBackgroundView)
        scrollView.addSubview(contentStackView)
        petContainerView.addSubview(petSpriteView)

        [
            petContainerView,
            nameLabel,
            makeStatusRow(),
            makeExperienceSection(),
            makeCareSection(),
            dangerLabel,
            makeCareButtonGrid(),
            levelUpButton,
            reviveButton
        ].forEach { contentStackView.addArrangedSubview($0) }

        #if DEBUG
            contentStackView.addArrangedSubview(debugLevelSpacer)
            contentStackView.addArrangedSubview(makeDebugLevelRow())
        #endif
    }

    override func configLayout() {
        scrollView.snp.makeConstraints { make in
            make.edges.equalTo(view.safeAreaLayoutGuide)
        }
        
        weatherBackgroundView.snp.makeConstraints { make in
            make.verticalEdges.equalTo(petContainerView)
            make.centerX.equalTo(petContainerView)
            make.width.equalTo(scrollView.frameLayoutGuide)
        }

        petContainerView.snp.makeConstraints { make in
            make.height.equalTo(scrollView.frameLayoutGuide.snp.width).multipliedBy(2.0 / 3.0)
        }

        petSpriteView.snp.makeConstraints { make in
            make.size.equalTo(160)
            make.bottom.equalToSuperview().inset(AppSpacing.space20)
            make.centerX.equalToSuperview()
        }

        contentStackView.snp.makeConstraints { make in
            make.top.equalToSuperview()
            make.bottom.equalToSuperview().inset(AppSpacing.space20)
            make.horizontalEdges.equalToSuperview().inset(AppSpacing.space20)
            make.width.equalToSuperview().offset(-AppSpacing.space20 * 2)
        }

        for button in [levelUpButton, reviveButton] {
            button.snp.makeConstraints { make in
                make.height.equalTo(48)
            }
        }

        #if DEBUG
            debugLevelSpacer.snp.makeConstraints { make in
                make.height.equalTo(scrollView.frameLayoutGuide.snp.height).multipliedBy(0.3)
            }
        #endif
    }

    override func configView() {
        weatherBackgroundView.isUserInteractionEnabled = false
        weatherBackgroundView.render(.clear)

        heartBarView.isAccessibilityElement = true
        heartBarView.accessibilityLabel = String(localized: "체력")
        levelUpButton.accessibilityIdentifier = "pet.levelUp"
        reviveButton.accessibilityIdentifier = "pet.revive"
        debugLevelDownButton.accessibilityIdentifier = "pet.levelMinus"
        debugLevelUpButton.accessibilityIdentifier = "pet.levelPlus"

        navigationItem.leftBarButtonItem = UIBarButtonItem(
            image: UIImage(systemName: "xmark"), style: .plain, target: nil, action: nil
        )
        navigationItem.leftBarButtonItem?.accessibilityIdentifier = "pet.close"
    }
}

// MARK: - 섹션 조립

extension PetViewController {
    private func makeStatusRow() -> UIView {
        let row = UIStackView(arrangedSubviews: [heartBarView, moodLabel])
        row.axis = .horizontal
        row.alignment = .center
        row.distribution = .equalSpacing
        row.spacing = AppSpacing.space12
        return row
    }

    private func makeExperienceSection() -> UIView {
        let container = UIView()
        let headerStack = UIStackView(arrangedSubviews: [levelLabel, experiencePercentLabel])
        headerStack.axis = .horizontal

        [headerStack, experienceGaugeView].forEach { container.addSubview($0) }

        headerStack.snp.makeConstraints { make in
            make.top.horizontalEdges.equalToSuperview()
        }

        experienceGaugeView.snp.makeConstraints { make in
            make.top.equalTo(headerStack.snp.bottom).offset(AppSpacing.space8)
            make.horizontalEdges.bottom.equalToSuperview()
            make.height.equalTo(12)
        }

        container.isAccessibilityElement = true
        container.accessibilityLabel = String(localized: "경험치")
        container.accessibilityIdentifier = "pet.experience"
        return container
    }

    private func makeCareSection() -> UIView {
        let stack = UIStackView(arrangedSubviews: careRowViews)
        stack.axis = .vertical
        stack.spacing = AppSpacing.space12
        return stack
    }

    private func makeDebugLevelRow() -> UIView {
        let row = UIStackView(arrangedSubviews: [debugLevelDownButton, debugLevelUpButton])
        row.axis = .horizontal
        row.spacing = AppSpacing.space12
        row.distribution = .fillEqually

        for button in [debugLevelDownButton, debugLevelUpButton] {
            button.snp.makeConstraints { make in
                make.height.equalTo(48)
            }
        }
        return row
    }

    private func makeCareButtonGrid() -> UIView {
        let buttons = careButtons.map(\.button)
        let rows = stride(from: 0, to: buttons.count, by: 2).map { index -> UIStackView in
            let row = UIStackView(arrangedSubviews: Array(buttons[index..<min(index + 2, buttons.count)]))
            row.axis = .horizontal
            row.spacing = AppSpacing.space12
            row.distribution = .fillEqually
            return row
        }

        let grid = UIStackView(arrangedSubviews: rows)
        grid.axis = .vertical
        grid.spacing = AppSpacing.space12

        for button in buttons {
            button.snp.makeConstraints { make in
                make.height.equalTo(48)
            }
        }
        return grid
    }
}

// MARK: - Bind

extension PetViewController {
    private func bind() {
        let careTapped = Observable.merge(
            careButtons.map { pair in
                pair.button.rx.tap.map { pair.stat }
            }
        )

        let input = PetViewModel.Input(
            viewWillAppear: rx.methodInvoked(#selector(viewWillAppear)).map { _ in },
            didBecomeActive: NotificationCenter.default.rx
                .notification(UIApplication.didBecomeActiveNotification)
                .map { _ in },
            careTapped: careTapped,
            levelUpTapped: levelUpButton.rx.tap.asObservable(),
            levelDeltaTapped: Observable.merge(
                debugLevelDownButton.rx.tap.map { -1 },
                debugLevelUpButton.rx.tap.map { 1 }
            ),
            reviveTapped: reviveConfirmed.asObservable()
        )

        let output = viewModel.transform(input: input)

        output.info
            .drive(with: self) { owner, info in
                owner.render(info)
            }.disposed(by: disposeBag)

        output.toastMessage
            .emit(with: self) { owner, message in
                owner.showToast(message)
            }.disposed(by: disposeBag)

        output.weatherType
            .drive(with: self) { owner, type in
                owner.weatherBackgroundView.render(type)
                owner.weatherBackgroundView.accessibilityIdentifier = "pet.weather.\(type.rawValue)"
            }.disposed(by: disposeBag)

        reviveButton.rx.tap
            .bind(with: self) { owner, _ in
                AlertPresenter.showAlert(
                    on: owner,
                    title: String(localized: "부활"),
                    message: String(localized: "경험치가 일부 차감돼요. 부활할까요?")
                ) {
                    owner.reviveConfirmed.accept(())
                }
            }.disposed(by: disposeBag)

        navigationItem.leftBarButtonItem?.rx.tap
            .bind(with: self) { owner, _ in
                owner.delegate?.petDidTapClose()
            }.disposed(by: disposeBag)
    }

    /// 정산 결과를 화면 전체에 반영
    private func render(_ info: PetDisplayInfo) {
        let pet = info.pet

        petSpriteView.render(
            sheetName: pet.type.sheetName(level: pet.level),
            clip: PetSpriteClip(mood: info.mood, isDead: pet.isDead)
        )

        nameLabel.text = pet.name
        moodLabel.text = pet.isDead ? String(localized: "세상을 떠났어요") : info.mood.title

        heartBarView.setHearts(info.hearts)
        heartBarView.accessibilityValue =
            String(localized: "\(Int(PetState.maxHP)) 중 \(Int(pet.state.hp))")

        levelLabel.text = "Lv. \(pet.level)"
        experiencePercentLabel.text = "\(Int(info.progress * 100))%"
        experienceGaugeView.setProgress(Float(info.progress), animated: true)
        experienceGaugeView.superview?.accessibilityValue = info.isMaxLevel
            ? String(localized: "레벨 \(pet.level), 최고 레벨")
            : String(localized: "레벨 \(pet.level), \(Int(info.progress * 100))퍼센트")

        for (row, stat) in zip(careRowViews, PetCareStat.allCases) {
            row.update(value: pet.state[keyPath: stat.keyPath])
        }

        renderDanger(pet)
        
        for pair in careButtons {
            pair.button.isEnabled = !pet.isDead
                && pet.state[keyPath: pair.stat.keyPath] < PetState.careThreshold
        }
        levelUpButton.isHidden = info.isMaxLevel
        levelUpButton.isEnabled = info.canLevelUp && !pet.isDead
        reviveButton.isHidden = !pet.isDead
    }

    private func renderDanger(_ pet: Pet) {
        let dangerStats = PetCareStat.allCases
            .filter { pet.state[keyPath: $0.keyPath] <= PetState.dangerThreshold }

        dangerLabel.isHidden = dangerStats.isEmpty
        guard !dangerStats.isEmpty else { return }

        let names = dangerStats.map(\.title).joined(separator: "·")
        dangerLabel.text = String(localized: "\(names)이(가) 위험해요. 체력이 줄고 있어요.")
    }
}
