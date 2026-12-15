import RxCocoa
import RxSwift
import SnapKit
import UIKit

protocol SettingTabViewControllerDelegate: AnyObject {
    func didTapSearchTheme()
    func didTapInquiry(mailBody: String)
    func didTapAppStore()
    func didTapPrivacyPolicy()
    func didTapClose()
}

final class SettingTabViewController: BaseViewController {
    weak var delegate: SettingTabViewControllerDelegate?
    private let disposeBag = DisposeBag()
    private let viewModel: SettingTabViewModel
    
    init(viewModel: SettingTabViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }
    
    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    typealias Section = SettingMenu.Category
    
    private var currentAppVersion: String = ""
    
    private let reminderSwitch = UISwitch()
    private let appearanceControl = UISegmentedControl(items: AppearanceMode.allCases.compactMap(\.icon))

    private let titleLabel: UILabel = {
        let label = UILabel()
        label.text = String(localized: "설정")
        label.font = UIKitAppFont.display
        label.textColor = UIKitAppColor.textPrimary
        return label
    }()

    private lazy var collectionView: UICollectionView = {
        let view = UICollectionView(frame: view.bounds, collectionViewLayout: createLayout())
        view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.backgroundColor = UIKitAppColor.groupedBackground
        view.alwaysBounceVertical = false
        view.bounces = true
        return view
    }()

    // swiftlint:disable:next implicitly_unwrapped_optional
    var dataSource: UICollectionViewDiffableDataSource<Section, SettingMenu>!
    
    override func viewDidLoad() {
        super.viewDidLoad()

        configHierarchy()
        configLayout()
        configView()
        
        configureDataSource()
        
        bind()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
        if let indexPath = collectionView.indexPathsForSelectedItems?.first {
            if let coordinator = transitionCoordinator {
                coordinator.animate(alongsideTransition: { _ in
                    self.collectionView.deselectItem(at: indexPath, animated: true)
                }, completion: { context in
                    if context.isCancelled {
                        self.collectionView.selectItem(at: indexPath, animated: false, scrollPosition: [])
                    }
                })
            } else {
                collectionView.deselectItem(at: indexPath, animated: animated)
            }
        }
    }
    
    override func configHierarchy() {
        view.addSubview(collectionView)
    }
    
    override func configLayout() {
        collectionView.snp.makeConstraints { make in
            make.top.equalTo(view.safeAreaLayoutGuide)
            make.horizontalEdges.bottom.equalToSuperview()
        }
    }
    
    override func configView() {
        view.backgroundColor = UIKitAppColor.groupedBackground

        navigationItem.rightBarButtonItem = UIBarButtonItem(
            image: UIImage(systemName: "xmark"), style: .plain, target: nil, action: nil
        )
        navigationItem.rightBarButtonItem?.accessibilityIdentifier = "setting.close"
        reminderSwitch.accessibilityIdentifier = "setting.reminderSwitch"
        appearanceControl.accessibilityIdentifier = "setting.appearanceControl"
    }

    private func createLayout() -> UICollectionViewLayout {
        var configuration = UICollectionLayoutListConfiguration(appearance: .insetGrouped)
        configuration.headerMode = .supplementary
        configuration.backgroundColor = UIKitAppColor.groupedBackground
        
        let layout = UICollectionViewCompositionalLayout.list(using: configuration)
        
        let config = UICollectionViewCompositionalLayoutConfiguration()
        config.interSectionSpacing = 0
        layout.configuration = config
        
        return layout
    }
}

// MARK: DiffableDataSource

extension SettingTabViewController {
    private func configureDataSource() {
        let cellRegistration = UICollectionView.CellRegistration<UICollectionViewListCell, SettingMenu> { [weak self] cell, _, setting in
            guard let self else { return }
            
            var contentConfiguration = UIListContentConfiguration.valueCell()
            contentConfiguration.text = "\(setting.icon)   \(setting.title)"
            
            var backgroundConfig = UIBackgroundConfiguration.listGroupedCell()
            backgroundConfig.backgroundColor = UIKitAppColor.card
            
            contentConfiguration.secondaryText = nil

            switch setting.action {
            case .appVersion:
                contentConfiguration.secondaryText = currentAppVersion
                contentConfiguration.secondaryTextProperties.color = UIKitAppColor.textSecondary
                cell.accessories = []
            case .studyReminder:
                cell.accessories = [
                    .customView(configuration: .init(
                        customView: reminderSwitch,
                        placement: .trailing()
                    ))
                ]
            case .appearanceMode:
                cell.accessories = [
                    .customView(configuration: .init(
                        customView: appearanceControl,
                        placement: .trailing(),
                        reservedLayoutWidth: .actual
                    ))
                ]
            default:
                cell.accessories = [.disclosureIndicator()]
            }
            
            cell.backgroundConfiguration = backgroundConfig
            cell.contentConfiguration = contentConfiguration
            cell.accessibilityIdentifier = "setting.menu.\(setting.action.rawValue)"
        }
        
        let headerRegistration = UICollectionView.SupplementaryRegistration<CustomHeaderView>(
            elementKind: UICollectionView.elementKindSectionHeader
        ) { [weak self] headerView, _, indexPath in
            guard let self else { return }
            let section = dataSource.snapshot().sectionIdentifiers[indexPath.section]
            headerView.configure(with: section.description)
        }
        
        dataSource = UICollectionViewDiffableDataSource<Section, SettingMenu>(collectionView: collectionView) {
            collectionView, indexPath, item -> UICollectionViewCell? in
            collectionView.dequeueConfiguredReusableCell(
                using: cellRegistration,
                for: indexPath,
                item: item
            )
        }
        
        dataSource.supplementaryViewProvider = { collectionView, elementKind, indexPath -> UICollectionReusableView? in
            if elementKind == UICollectionView.elementKindSectionHeader {
                return collectionView.dequeueConfiguredReusableSupplementary(
                    using: headerRegistration, for: indexPath
                )
            }
            return nil
        }
    }
}

// MARK: - viewModel biding

extension SettingTabViewController {
    private func bind() {
        let input = SettingTabViewModel.Input(
            itemSelected: collectionView.rx.itemSelected.compactMap { [weak self] indexPath in
                self?.dataSource.itemIdentifier(for: indexPath)
            },
            reminderToggled: reminderSwitch.rx.isOn.changed.asObservable(),
            appearanceSelected: appearanceControl.rx.selectedSegmentIndex.changed
                .map { AppearanceMode.allCases[$0] }
        )
        let output = viewModel.transform(input: input)

        output.alertMessage
            .emit(with: self) { owner, message in
                AlertPresenter.showNotificationAlert(on: owner, title: String(localized: "알림"), message: message)
            }.disposed(by: disposeBag)

        navigationItem.rightBarButtonItem?.rx.tap
            .bind(with: self) { owner, _ in
                owner.delegate?.didTapClose()
            }.disposed(by: disposeBag)

        output.appVersion
            .drive(with: self) { owner, version in
                owner.currentAppVersion = version
            }.disposed(by: disposeBag)
        
        output.isReminderOn
            .drive(with: self) { owner, isOn in
                owner.reminderSwitch.isOn = isOn
            }.disposed(by: disposeBag)

        output.appearanceMode
            .drive(with: self) { owner, mode in
                owner.appearanceControl.selectedSegmentIndex = AppearanceMode.allCases.firstIndex(of: mode) ?? 0
            }.disposed(by: disposeBag)

        output.sections
            .drive(with: self) { owner, sections in
                for section in sections {
                    var sectionSnapshot = NSDiffableDataSourceSectionSnapshot<SettingMenu>()
                    sectionSnapshot.append(section.items)
                    owner.dataSource.apply(
                        sectionSnapshot,
                        to: section.category,
                        animatingDifferences: false
                    )
                }
            }.disposed(by: disposeBag)
        
        output.action
            .emit(with: self) { owner, action in
                switch action {
                case .studyReminder, .appearanceMode:
                    owner.collectionView.indexPathsForSelectedItems?.forEach {
                        owner.collectionView.deselectItem(at: $0, animated: true)
                    }
                case .searchTheme:
                    owner.delegate?.didTapSearchTheme()
                case .inquiry:
                    break
                case .appStore:
                    owner.delegate?.didTapAppStore()
                case .privacyPolicy:
                    owner.delegate?.didTapPrivacyPolicy()
                case .appVersion:
                    owner.collectionView.indexPathsForSelectedItems?.forEach {
                        owner.collectionView.deselectItem(at: $0, animated: true)
                    }
                }
            }.disposed(by: disposeBag)
        
        output.mailBody
            .emit(with: self) { owner, body in
                owner.delegate?.didTapInquiry(mailBody: body)
            }.disposed(by: disposeBag)
    }
}
