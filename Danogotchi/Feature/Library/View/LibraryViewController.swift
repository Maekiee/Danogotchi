import RxCocoa
import RxSwift
import SnapKit
import UIKit

protocol LibraryViewControllerDelegate: AnyObject {
    func libraryDidTapClose()
    func libraryDidTapMore(key: VocabBookKey)
}

final class LibraryViewController: BaseViewController {
    private let disposeBag = DisposeBag()
    private let viewModel: LibraryViewModel
    weak var delegate: LibraryViewControllerDelegate?
    
    init(viewModel: LibraryViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }
    
    @available(*, unavailable)
    @MainActor
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    // MARK: 컬렉션 뷰

    private enum Section {
        case main
    }
    
    private typealias DataSource = UICollectionViewDiffableDataSource<Section, VocabBookCardInfo>

    private typealias Snapshot = NSDiffableDataSourceSnapshot<Section, VocabBookCardInfo>
    
    // swiftlint:disable:next implicitly_unwrapped_optional
    private var dataSource: DataSource!
    
    // MARK: UI 프로퍼티

    private let navigationTitleLabel: UILabel = {
        let label = UILabel()
        label.text = "Vocabulary"
        label.font = UIKitAppFont.headline
        label.alpha = 0
        return label
    }()

    private lazy var collectionView: UICollectionView = {
        let view = UICollectionView(
            frame: .zero,
            collectionViewLayout: createLayout()
        )
        view.alwaysBounceVertical = false
        view.showsVerticalScrollIndicator = false
        view.backgroundColor = UIKitAppColor.background
        return view
    }()
    
    override func viewDidLoad() {
        super.viewDidLoad()
        configHierarchy()
        configLayout()
        configView()
        configDataSource()
        bind()
    }
    
    override func configHierarchy() {
        [
            collectionView
        ].forEach { view.addSubview($0) }
    }
    
    override func configLayout() {
        collectionView.snp.makeConstraints { make in
            make.top.equalTo(view.safeAreaLayoutGuide)
            make.horizontalEdges.bottom.equalToSuperview()
        }
    }
    
    override func configView() {
        navigationItem.titleView = navigationTitleLabel
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            image: UIImage(systemName: "xmark"), style: .plain, target: nil, action: nil
        )
        navigationItem.rightBarButtonItem?.accessibilityIdentifier = "library.close"
    }
}

extension LibraryViewController {
    private func bind() {
        let input = LibraryViewModel.Input(
            viewWillAppear: rx.methodInvoked(#selector(viewWillAppear)).map { _ in }
        )
        let output = viewModel.transform(input: input)

        output.alertMessage
            .emit(with: self) { owner, message in
                AlertPresenter.showNotificationAlert(on: owner, title: String(localized: "알림"), message: message)
            }.disposed(by: disposeBag)

        output.bookItems
            .drive(with: self) { owner, items in
                owner.applySnapshot(items: items)
            }.disposed(by: disposeBag)
        
        Observable.merge(
            collectionView.rx.didEndDisplayingSupplementaryView
                .filter { $0.elementKind == UICollectionView.elementKindSectionHeader }
                .map { _ in true },
            collectionView.rx.willDisplaySupplementaryView
                .filter { $0.elementKind == UICollectionView.elementKindSectionHeader }
                .map { _ in false }
        )
        .distinctUntilChanged()
        .bind(with: self) { owner, shouldShowNavBarTitle in
            UIView.animate(
                withDuration: 0.2,
                delay: 0,
                options: [.beginFromCurrentState, .allowUserInteraction]
            ) {
                owner.navigationTitleLabel.alpha = shouldShowNavBarTitle ? 1 : 0
            }
        }.disposed(by: disposeBag)
        
        navigationItem.rightBarButtonItem?.rx.tap
            .bind(with: self) { owner, _ in
                owner.delegate?.libraryDidTapClose()
            }.disposed(by: disposeBag)
    }
}

// MARK: CollectionView Layout

extension LibraryViewController {
    private func createLayout() -> UICollectionViewLayout {
        let itemSize = NSCollectionLayoutSize(
            widthDimension: .fractionalWidth(1.0),
            heightDimension: .fractionalHeight(1)
        )
        let item = NSCollectionLayoutItem(layoutSize: itemSize)
        
        let groupSize = NSCollectionLayoutSize(
            widthDimension: .fractionalWidth(1),
            heightDimension: .absolute(144)
        )
        let group = NSCollectionLayoutGroup.vertical(
            layoutSize: groupSize,
            subitems: [item]
        )
        
        let section = NSCollectionLayoutSection(group: group)
        section.interGroupSpacing = AppSpacing.space16
        section.contentInsets = NSDirectionalEdgeInsets(
            top: AppSpacing.space16,
            leading: AppSpacing.space16,
            bottom: AppSpacing.space16,
            trailing: AppSpacing.space16,
        )
        
        let headerSize = NSCollectionLayoutSize(
            widthDimension: .fractionalWidth(1.0),
            heightDimension: .estimated(44)
        )
        let header = NSCollectionLayoutBoundarySupplementaryItem(
            layoutSize: headerSize,
            elementKind: UICollectionView.elementKindSectionHeader,
            alignment: .top
        )
        section.boundarySupplementaryItems = [header]
        
        return UICollectionViewCompositionalLayout(section: section)
    }
    
    private func configDataSource() {
        let registration = UICollectionView.CellRegistration
        <VocabTopicCardCollectionViewCell, VocabBookCardInfo> { [weak self] cell, _, item in
            guard let self else { return }
            cell.binding(with: item)

            cell.buttonTap
                .map { item.key }
                .bind(with: self) { owner, key in
                    owner.delegate?.libraryDidTapMore(key: key)
                }.disposed(by: cell.disposeBag)
        }
        
        let headerRegistration = UICollectionView.SupplementaryRegistration<UICollectionViewListCell>(
            elementKind: UICollectionView.elementKindSectionHeader
        ) { supplementaryView, _, _ in
            var config = supplementaryView.defaultContentConfiguration()
            config.text = "Vocabulary"
            config.textProperties.font = UIKitAppFont.title1
            config.textProperties.color = UIKitAppColor.textPrimary
            config.directionalLayoutMargins = .zero
            supplementaryView.contentConfiguration = config
        }
        
        dataSource = DataSource(collectionView: collectionView) {
            collectionView, indexPath, itemIdentifier in
            collectionView.dequeueConfiguredReusableCell(
                using: registration,
                for: indexPath,
                item: itemIdentifier
            )
        }
        
        dataSource.supplementaryViewProvider = { collectionView, _, indexPath in
            collectionView.dequeueConfiguredReusableSupplementary(
                using: headerRegistration,
                for: indexPath
            )
        }
    }
    
    private func applySnapshot(items: [VocabBookCardInfo]) {
        var snapshot = Snapshot()
        snapshot.appendSections([.main])
        snapshot.appendItems(items, toSection: .main)
        dataSource.apply(snapshot, animatingDifferences: false)
    }
}
