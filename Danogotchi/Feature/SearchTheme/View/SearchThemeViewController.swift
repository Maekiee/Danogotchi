import RxCocoa
import RxSwift
import SnapKit
import UIKit

@MainActor
protocol SearchThemeViewControllerDelegate: AnyObject {
    func didSelectTheme()
    func didTapMyPhoto()
}

final class SearchThemeViewController: BaseViewController {
    weak var delegate: SearchThemeViewControllerDelegate?
    
    private let entryMode: SearchThemeEntryMode
    private let disposeBag = DisposeBag()
    private let viewModel: SearchThemeViewModel
    private let selectedThemeUrl = BehaviorRelay<String?>(value: nil)

    private enum Section {
        case main
    }
    
    private typealias DataSource = UICollectionViewDiffableDataSource<Section, ThemeImageViewData>
    private typealias Snapshot = NSDiffableDataSourceSnapshot<Section, ThemeImageViewData>
    
    // swiftlint:disable:next implicitly_unwrapped_optional
    private var dataSource: DataSource!
    private var imageDataList: [ThemeImageViewData] = []
    private let waterfallLayout = WaterfallLayout()
    private let imageLoader = RemoteImageLoader()

    private let titleText: UILabel = {
        let label = UILabel()
        label.text = String(localized: "배경 테마를 골라주세요")
        label.font = UIKitAppFont.font(.semibold, size: 28)
        label.textColor = UIKitAppColor.textPrimary
        label.numberOfLines = 0
        return label
    }()

    private let myPhotoButton: UIButton = {
        let button = UIButton(type: .system)
        button.setImage(UIImage(systemName: "photo.on.rectangle"), for: .normal)
        button.tintColor = UIKitAppColor.textPrimary
        button.accessibilityLabel = String(localized: "내 사진으로 지정")
        button.accessibilityIdentifier = "searchTheme.myPhoto"
        return button
    }()

    private let textField = UIKitRoundedTextField(placeholder: String(localized: "이미지를 검색해주세요"))
    private lazy var collectionView: UICollectionView = {
        waterfallLayout.delegate = self
        let view = UICollectionView(
            frame: .zero,
            collectionViewLayout: waterfallLayout
        )
        view.showsVerticalScrollIndicator = false
        view.backgroundColor = UIKitAppColor.background
        return view
    }()

    private lazy var  submitButton: UIKitPrimaryFillButton = {
        let button = entryMode == .onboarding ? String(localized: "시작하기") : String(localized: "수정하기")
        return UIKitPrimaryFillButton(title: button)
    }()

    private let savingIndicator: UIActivityIndicatorView = {
        let view = UIActivityIndicatorView(style: .large)
        view.color = UIKitAppColor.textPrimary
        view.hidesWhenStopped = true
        return view
    }()
    
    init(
        mode: SearchThemeEntryMode,
        viewModel: SearchThemeViewModel
    ) {
        entryMode = mode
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
        
        configDataSource()
        
        bind()
    }
    
    override func configHierarchy() {
        [
            titleText,
            myPhotoButton,
            textField,
            collectionView,
            submitButton,
            savingIndicator
        ].forEach { view.addSubview($0) }
    }
    
    override func configLayout() {
        titleText.snp.makeConstraints { make in
            make.top.equalTo(view.safeAreaLayoutGuide).offset(AppSpacing.space16)
            make.leading.equalToSuperview().inset(AppSpacing.space20)
            make.trailing.lessThanOrEqualTo(myPhotoButton.snp.leading).offset(-AppSpacing.space8)
        }

        myPhotoButton.snp.makeConstraints { make in
            make.centerY.equalTo(titleText)
            make.trailing.equalToSuperview().inset(AppSpacing.space20)
            make.size.equalTo(44)
        }

        textField.snp.makeConstraints { make in
            make.top.equalTo(titleText.snp.bottom).offset(AppSpacing.space12)
            make.horizontalEdges.equalToSuperview().inset(AppSpacing.space16)
            make.height.equalTo(48)
        }
        
        collectionView.snp.makeConstraints { make in
            make.top.equalTo(textField.snp.bottom).offset(AppSpacing.space4)
            make.horizontalEdges.equalToSuperview()
            make.bottom.equalToSuperview()
        }
        
        submitButton.snp.makeConstraints { make in
            make.bottom.equalTo(view.safeAreaLayoutGuide).offset(-AppSpacing.space20)
            make.horizontalEdges.equalToSuperview().inset(AppSpacing.space20)
            make.height.equalTo(48)
        }

        savingIndicator.snp.makeConstraints { make in
            make.center.equalTo(collectionView)
        }
    }

    override func configView() {
        textField.accessibilityIdentifier = "searchTheme.searchField"
        submitButton.accessibilityIdentifier = "searchTheme.submit"
        myPhotoButton.isHidden = entryMode != .onboarding
        guard entryMode == .settings else { return }

        navigationItem.rightBarButtonItem = UIBarButtonItem(
            image: UIImage(systemName: "photo.on.rectangle"), style: .plain, target: nil, action: nil
        )
        navigationItem.rightBarButtonItem?.accessibilityIdentifier = "searchTheme.myPhoto"
    }
}

extension SearchThemeViewController {
    private func bind() {
        let loadNextPage = PublishRelay<Void>()
        
        let input = SearchThemeViewModel.Input(
            viewWillAppear: rx.methodInvoked(#selector(viewWillAppear)).map {
                _ in
            },
            searchText: textField.rx.text.orEmpty.asObservable(),
            loadNextPage: loadNextPage.asObservable(),
            textEndTrigger: textField.rx.controlEvent(.editingDidEndOnExit).asObservable(),
            selectedTheme: selectedThemeUrl.asObservable(),
            submitTapped: submitButton.rx.tap.asObservable()
        )
        let output = viewModel.transform(input: input)
        
        output.themeImageList
            .drive(with: self) { owner, imageList in
                owner.imageDataList = imageList
                owner.waterfallLayout.invalidateLayout()
                owner.applySnapshot(items: imageList)
            }.disposed(by: disposeBag)
        
        output.isEmptyResult
            .drive(with: self) { owner, isEmpty in
                if isEmpty {
                    owner.collectionView.setView(title: String(localized: "검색 결과가 없습니다"))
                } else {
                    owner.collectionView.restore()
                }
            }.disposed(by: disposeBag)
        
        collectionView.rx.contentOffset
            .map { [weak self] offset in
                guard let self else { return false }
                let contentHeight = collectionView.contentSize.height
                let scrollViewHeight = collectionView.frame.height
                let offsetY = offset.y
                return offsetY > contentHeight - scrollViewHeight - 100
            }.distinctUntilChanged()
            .filter(\.self)
            .map { _ in () }
            .bind(to: loadNextPage)
            .disposed(by: disposeBag)
        
        collectionView.rx.itemSelected
            .bind(with: self) { owner, indexPath in
                guard let selectedItem = owner.dataSource.itemIdentifier(for: indexPath) else {
                    return
                }
                
                let newUrl = (owner.selectedThemeUrl.value == selectedItem.themeImageUrl) ? nil : selectedItem.themeImageUrl
                owner.selectedThemeUrl.accept(newUrl)
            }.disposed(by: disposeBag)
        
        selectedThemeUrl
            .distinctUntilChanged()
            .bind(with: self) { owner, _ in
                var currentSnapshot = owner.dataSource.snapshot()
                let allItems = currentSnapshot.itemIdentifiers
                currentSnapshot.reconfigureItems(allItems)
                owner.dataSource.apply(currentSnapshot, animatingDifferences: false)
            }.disposed(by: disposeBag)
        
        output.buttonEnable
            .drive(submitButton.rx.isHidden)
            .disposed(by: disposeBag)

        output.isSaving
            .drive(with: self) { owner, isSaving in
                if isSaving {
                    owner.savingIndicator.startAnimating()
                } else {
                    owner.savingIndicator.stopAnimating()
                }
                owner.submitButton.isEnabled = !isSaving
                owner.myPhotoButton.isEnabled = !isSaving
                owner.navigationItem.rightBarButtonItem?.isEnabled = !isSaving
                owner.collectionView.isUserInteractionEnabled = !isSaving
                owner.textField.isEnabled = !isSaving
            }.disposed(by: disposeBag)

        output.alertMessage
            .emit(with: self) { owner, message in
                AlertPresenter.showNotificationAlert(on: owner, title: String(localized: "알림"), message: message)
            }.disposed(by: disposeBag)

        output.themeSaved
            .emit(with: self) { owner, _ in
                owner.delegate?.didSelectTheme()
            }.disposed(by: disposeBag)

        Observable.merge(
            myPhotoButton.rx.tap.asObservable(),
            navigationItem.rightBarButtonItem?.rx.tap.asObservable() ?? .empty()
        )
        .bind(with: self) { owner, _ in
            owner.delegate?.didTapMyPhoto()
        }.disposed(by: disposeBag)
    }
}

// MARK: - WaterfallLayoutDelegate

extension SearchThemeViewController: WaterfallLayoutDelegate {
    func collectionView(_: UICollectionView, heightForItemAt indexPath: IndexPath, width: CGFloat) -> CGFloat {
        guard indexPath.item < imageDataList.count else { return 200 }
        let item = imageDataList[indexPath.item]
        return width * item.aspectRatio
    }
}

// MARK: - 컬렉션 뷰

extension SearchThemeViewController {
    private func configDataSource() {
        let cellRegistration = UICollectionView.CellRegistration<ThemeImageCollectionViewCell, ThemeImageViewData> {
            [weak self] cell, _, item in
            guard let self else { return }
            cell.configBind(
                with: item,
                isSelected: item.themeImageUrl == selectedThemeUrl.value,
                loader: imageLoader
            )
        }
        
        dataSource = DataSource(collectionView: collectionView) {
            collectionView,
            indexPath,
            itemIdentifier in
            collectionView.dequeueConfiguredReusableCell(
                using: cellRegistration,
                for: indexPath,
                item: itemIdentifier
            )
        }
    }
    
    private func applySnapshot(items: [ThemeImageViewData]) {
        var snapshot = Snapshot()
        snapshot.appendSections([.main])
        snapshot.appendItems(items)
        dataSource.apply(snapshot, animatingDifferences: true)
    }
}
