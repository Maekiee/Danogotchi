import OSLog
import RxCocoa
import RxSwift
import SnapKit
import UIKit

protocol ExploreVocabViewControllerDelegate: AnyObject {
    func exploreVocabDidTapLibrary()
    func exploreVocabDidTapSetting()
    func didTapCalendarButton()
    func exploreVocabDidTapStartQuiz(quizData: QuizData)
    func didTapPet()
}

final class ExploreVocabViewController: BaseViewController {
    private let disposeBag = DisposeBag()
    private let viewModel: ExploreVocabViewModel
    weak var delegate: ExploreVocabViewControllerDelegate?

    private enum Section {
        case main
    }

    private struct LoopItem: Hashable {
        let page: Int
        let info: VocabDisplayInfo
    }

    private typealias DataSource = UICollectionViewDiffableDataSource<Section, LoopItem>
    private typealias Snapshot = NSDiffableDataSourceSnapshot<Section, LoopItem>

    // swiftlint:disable:next implicitly_unwrapped_optional
    private var dataSource: DataSource!
    
    private static let loopCopyCount = 3
    private var baseItems: [VocabDisplayInfo] = []
    private var pendingRecenterPage: Int?

    private var currentThemeImageFileURL: URL?
    private var themeDecodeTask: Task<Void, Never>?
    private let backgroundMaxPixelSize: Int

    init(viewModel: ExploreVocabViewModel, backgroundMaxPixelSize: Int) {
        self.viewModel = viewModel
        self.backgroundMaxPixelSize = backgroundMaxPixelSize
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - UI 프로퍼티

    private let themeBackgroundImage: UIImageView = {
        let view = UIImageView()
        view.contentMode = .scaleAspectFill
        return view
    }()

    private let settingTabButton: UIKitCircularIconButton = {
        let button = UIKitCircularIconButton(systemName: "gearshape")
        button.accessibilityIdentifier = "explore.setting"
        return button
    }()

    private let calendarButton: UIKitCircularIconButton = {
        let button = UIKitCircularIconButton(systemName: "calendar")
        button.accessibilityIdentifier = "explore.studyStats"
        return button
    }()

    private let openPetButton: UIKitCircularIconButton = {
        let button = UIKitCircularIconButton(assetNamed: "pet-icon")
        button.accessibilityIdentifier = "explore.pet"
        return button
    }()

    private let showLibraryVCButton: UIKitCircularIconButton = {
        let button = UIKitCircularIconButton(systemName: "square.grid.2x2")
        button.accessibilityIdentifier = "explore.library"
        return button
    }()

    let startLearningButton: UIButton = {
        var config = UIButton.Configuration.filled()
        config.title = String(localized: "학습하기")
        let symbolConfig = UIImage.SymbolConfiguration(pointSize: 18, weight: .medium, scale: .default)
        config.image = UIImage(systemName: "graduationcap", withConfiguration: symbolConfig)
        config.imagePadding = AppSpacing.space4
        config.baseForegroundColor = UIKitAppColor.white
        config.background.backgroundColor = UIKitAppColor.black.withAlphaComponent(
            0.25
        )
        config.background.cornerRadius = AppSpacing.space24
        config.background.visualEffect = UIBlurEffect(
            style: .systemMaterialDark
        )
        config.contentInsets = NSDirectionalEdgeInsets(
            top: AppSpacing.space12,
            leading: AppSpacing.space12,
            bottom: AppSpacing.space12,
            trailing: AppSpacing.space16
        )
        let button = UIButton(configuration: config)
        button.configuration?.titleTextAttributesTransformer =
            UIConfigurationTextAttributesTransformer { incoming in
                var outgoing = incoming
                outgoing.font = UIKitAppFont.label
                return outgoing
            }
        button.accessibilityIdentifier = "explore.startLearning"
        return button
    }()

    private let collectionView: UICollectionView = {
        let view = UICollectionView(
            frame: .zero,
            collectionViewLayout: ExploreVocabViewController.layout()
        )
        view.isPagingEnabled = true
        view.showsVerticalScrollIndicator = false
        view.backgroundColor = .clear
        view.decelerationRate = .fast
        view.contentInsetAdjustmentBehavior = .never
        return view
    }()

    private let saveVocabRelay = PublishRelay<VocabDisplayInfo>()
    private let speakTappedRelay = PublishRelay<String>()
    private let speakingTextRelay = BehaviorRelay<String?>(value: nil)

    override func viewDidLoad() {
        super.viewDidLoad()
        configHierarchy()
        configLayout()
        configView()
        configDataSource()
        bind()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        guard let page = pendingRecenterPage, pageHeight > 0 else { return }
        pendingRecenterPage = nil
        moveTo(page: page)
    }

    override func configHierarchy() {
        [
            themeBackgroundImage,
            collectionView,
            showLibraryVCButton,
            settingTabButton,
            calendarButton,
            startLearningButton,
            openPetButton
            
        ].forEach { view.addSubview($0) }
    }

    override func configLayout() {
        themeBackgroundImage.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        
        showLibraryVCButton.snp.makeConstraints { make in
            make.bottom.equalTo(view.safeAreaLayoutGuide).offset(-AppSpacing.space20)
            make.leading.equalTo(view.safeAreaLayoutGuide).offset(AppSpacing.space20)
        }
        
        collectionView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        
        startLearningButton.snp.makeConstraints { make in
            make.bottom.equalTo(view.safeAreaLayoutGuide).offset(-AppSpacing.space20)
            make.centerX.equalToSuperview()
            make.height.equalTo(AppSpacing.space24 * 2)
        }
        
        openPetButton.snp.makeConstraints { make in
            make.bottom.equalTo(view.safeAreaLayoutGuide).offset(-AppSpacing.space20)
            make.trailing.equalTo(view.safeAreaLayoutGuide).offset(-AppSpacing.space20)
        }
        
        settingTabButton.snp.makeConstraints { make in
            make.top.equalTo(view.safeAreaLayoutGuide).offset(AppSpacing.space8)
            make.leading.equalTo(view.safeAreaLayoutGuide).offset(AppSpacing.space20)
        }

        calendarButton.snp.makeConstraints { make in
            make.top.equalTo(view.safeAreaLayoutGuide).offset(AppSpacing.space8)
            make.trailing.equalTo(view.safeAreaLayoutGuide).offset(-AppSpacing.space20)
        }
    }
}

extension ExploreVocabViewController {
    private func updateBackgroundImage(with fileURL: URL?) {
        guard currentThemeImageFileURL != fileURL else { return }
        currentThemeImageFileURL = fileURL

        themeDecodeTask?.cancel()

        guard let fileURL else {
            themeBackgroundImage.image = nil
            return
        }

        let maxPixelSize = backgroundMaxPixelSize
        themeDecodeTask = Task { @MainActor [weak self] in
            let image = await Task.detached(priority: .userInitiated) {
                ImageDecoder.decode(fileURL: fileURL, maxPixelSize: maxPixelSize)
            }.value

            guard !Task.isCancelled, let self, let image else { return }

            UIView.transition(
                with: themeBackgroundImage,
                duration: 0.3,
                options: .transitionCrossDissolve
            ) {
                self.themeBackgroundImage.image = image
            }
        }
    }
    
    private func bind() {
        let input = ExploreVocabViewModel.Input(
            viewWillAppear: rx.methodInvoked(#selector(viewWillAppear)).map {
                _ in
            },
            startLearningTapped: startLearningButton.rx.tap.asObservable(),
            saveVocabTrigger: saveVocabRelay.asObservable(),
            speakTapped: speakTappedRelay.asObservable()
        )

        let output = viewModel.transform(input: input)

        output.themeImageFileURL
            .drive(with: self) { owner, fileURL in
                owner.updateBackgroundImage(with: fileURL)
            }
            .disposed(by: disposeBag)

        output.speakingText
            .drive(speakingTextRelay)
            .disposed(by: disposeBag)

        output.wordItems
            .drive(with: self) { owner, wordList in
                owner.collectionView.isHidden = wordList.isEmpty
                owner.applySnapshot(items: wordList)
            }.disposed(by: disposeBag)

        output.startQuiz
            .emit(with: self) { owner, quizData in
                owner.delegate?.exploreVocabDidTapStartQuiz(quizData: quizData)
            }.disposed(by: disposeBag)

        output.alertMessage
            .emit(with: self) { owner, message in
                AlertPresenter.showNotificationAlert(on: owner, title: String(localized: "알림"), message: message)
            }.disposed(by: disposeBag)

        showLibraryVCButton.rx.tap
            .bind(with: self) { owner, _ in
                owner.delegate?.exploreVocabDidTapLibrary()
            }.disposed(by: disposeBag)
        
        settingTabButton.rx.tap
            .bind(with: self) { owner, _ in
                owner.delegate?.exploreVocabDidTapSetting()
            }.disposed(by: disposeBag)

        calendarButton.rx.tap
            .bind(with: self) { owner, _ in
                owner.delegate?.didTapCalendarButton()
            }.disposed(by: disposeBag)
        
        openPetButton.rx.tap
            .bind(with: self) { owner, _ in
                AppLogger.ui.debug("펫 탭 오픈")
                owner.delegate?.didTapPet()
            }.disposed(by: disposeBag)

        Observable.merge(
            collectionView.rx.didEndDecelerating.asObservable(),
            collectionView.rx.didEndDragging.filter { !$0 }.map { _ in () }
        )
        .bind(with: self) { owner, _ in
            owner.recenterIfNeeded()
        }.disposed(by: disposeBag)
    }
}

// MARK: - CollectionView

extension ExploreVocabViewController {
    private func configDataSource() {
        let cellRegistration = UICollectionView.CellRegistration<
            MainWordCardCollectionViewCell, LoopItem
        > { [weak self] cell, _, loopItem in
            guard let self else { return }
            let item = loopItem.info
            cell.disposeBag = DisposeBag()

            cell.configure(
                with: item,
                parentVC: self,
                isSaved: item.isSaved,
                showsSaveButton: item.word.isSaveable
            )

            cell.onTouchTopIcon
                .map { item.cardTitle }
                .bind(to: speakTappedRelay)
                .disposed(by: cell.disposeBag)

            cell.onSaveVocab
                .map { item }
                .bind(to: saveVocabRelay)
                .disposed(by: cell.disposeBag)

            speakingTextRelay
                .map { $0 == item.cardTitle }
                .distinctUntilChanged()
                .bind(with: cell) { cell, isSpeaking in
                    cell.setSpeaking(isSpeaking)
                }.disposed(by: cell.disposeBag)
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

    private func applySnapshot(items: [VocabDisplayInfo]) {
        let isSameList = baseItems.map(\.word.id) == items.map(\.word.id)
        baseItems = items

        let isLoopEnabled = items.count > 1
        collectionView.isScrollEnabled = isLoopEnabled

        let copies = isLoopEnabled ? Self.loopCopyCount : 1
        let loopItems = (0..<(items.count * copies)).map { page in
            LoopItem(page: page, info: items[page % items.count])
        }

        var snapshot = Snapshot()
        snapshot.appendSections([.main])
        snapshot.appendItems(loopItems)
        dataSource.apply(snapshot, animatingDifferences: false) { [weak self] in
            guard let self, !isSameList else { return }
            moveTo(page: middlePageStart)
        }
    }

    // MARK: - 무한 스크롤

    private var pageHeight: CGFloat { collectionView.bounds.height }
    private var middlePageStart: Int { baseItems.count * (Self.loopCopyCount / 2) }

    private func moveTo(page: Int) {
        guard pageHeight > 0 else {
            pendingRecenterPage = page
            return
        }
        collectionView.layoutIfNeeded()
        collectionView.setContentOffset(
            CGPoint(x: 0, y: CGFloat(page) * pageHeight),
            animated: false
        )
    }

    /// 가장자리 벌에 도달하면 같은 카드의 가운데 벌로 이동
    private func recenterIfNeeded() {
        let count = baseItems.count
        guard count > 1, pageHeight > 0 else { return }

        let page = Int((collectionView.contentOffset.y / pageHeight).rounded())
        guard page < middlePageStart || page >= middlePageStart + count else { return }
        moveTo(page: (page % count) + middlePageStart)
    }

    private static func layout() -> UICollectionViewLayout {
        let item = NSCollectionLayoutItem(
            layoutSize: NSCollectionLayoutSize(
                widthDimension: .fractionalWidth(1.0),
                heightDimension: .fractionalHeight(1.0)
            )
        )

        let groupSize = NSCollectionLayoutSize(
            widthDimension: .fractionalWidth(1.0),
            heightDimension: .fractionalHeight(1.0)
        )

        let group = NSCollectionLayoutGroup.vertical(
            layoutSize: groupSize,
            subitems: [item]
        )

        let section = NSCollectionLayoutSection(group: group)

        return UICollectionViewCompositionalLayout(section: section)
    }
}
