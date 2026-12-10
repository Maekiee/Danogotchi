import Foundation
import OSLog
import RxCocoa
import RxSwift

final class SearchThemeViewModel: BaseViewModel {
    private static let networkErrorMessage = String(localized: "잠시후 다시 시도해주세요")

    private let disposeBag = DisposeBag()
    private let searchThemeUseCase: SearchThemeUseCase
    private let saveThemeUseCase: SaveThemeUseCase
    private let reportError: (Error) -> Void
    private var searchTask: Task<Void, Never>?
    private var saveTask: Task<Void, Never>?

    init(
        searchThemeUseCase: SearchThemeUseCase,
        saveThemeUseCase: SaveThemeUseCase,
        reportError: @escaping (Error) -> Void
    ) {
        self.searchThemeUseCase = searchThemeUseCase
        self.saveThemeUseCase = saveThemeUseCase
        self.reportError = reportError
    }

    deinit {
        searchTask?.cancel()
        saveTask?.cancel()
    }

    struct Input {
        let viewWillAppear: Observable<Void>
        let searchText: Observable<String>
        let loadNextPage: Observable<Void>
        let textEndTrigger: Observable<Void>
        let selectedTheme: Observable<String?>
        let submitTapped: Observable<Void>
    }
    
    struct Output {
        let themeImageList: Driver<[ThemeImageViewData]>
        let isEmptyResult: Driver<Bool>
        let buttonEnable: Driver<Bool>
        let alertMessage: Signal<String>
        let themeSaved: Signal<Void>
        let isSaving: Driver<Bool>
    }
    
    func transform(input: Input) -> Output {
        let imageItems = BehaviorRelay<[ThemeImageViewData]>(value: [])
        let nextPage = BehaviorRelay<Int>(value: 1)
        let totalImageCount = BehaviorRelay<Int>(value: 0)
        let currentSearchWord = BehaviorRelay<String>(value: "")
        let isLoading = BehaviorRelay<Bool>(value: false)
        let isEmptyResult = BehaviorRelay<Bool>(value: false)
        
        let submitButtonIsHidden = BehaviorRelay<Bool>(value: true)
        let alertMessageRelay = PublishRelay<String>()
        let themeSavedRelay = PublishRelay<Void>()
        let isSaving = BehaviorRelay<Bool>(value: false)

        // 초기 조회·검색·페이지 요청을 하나의 Task로 관리
        func loadPhotos(owner: SearchThemeViewModel, query: String, page: Int) {
            owner.searchTask?.cancel()
            isLoading.accept(true)

            if page == 1 {
                currentSearchWord.accept(query)
                nextPage.accept(1)
                totalImageCount.accept(0)
                imageItems.accept([])
                isEmptyResult.accept(false)
            }

            let useCase = owner.searchThemeUseCase
            let reportError = owner.reportError
            owner.searchTask = Task { @MainActor in
                defer {
                    if !Task.isCancelled { isLoading.accept(false) }
                }

                do {
                    let entity = try await useCase.execute(query: query, page: page)
                    try Task.checkCancellation()

                    let items = entity.results.map { ThemeImageViewData(from: $0) }
                    totalImageCount.accept(entity.total)
                    nextPage.accept(page + 1)
                    imageItems.accept(page == 1 ? items : imageItems.value + items)
                    isEmptyResult.accept(imageItems.value.isEmpty)
                } catch {
                    guard !Task.isCancelled, !(error is CancellationError) else { return }
                    isEmptyResult.accept(false)
                    AppLogger.network.error("테마 조회 실패(page=\(page)): \(String(describing: error), privacy: .public)")
                    reportError(error)
                    alertMessageRelay.accept(Self.networkErrorMessage)
                }
            }
        }

        input.viewWillAppear
            .take(1)
            .observe(on: MainScheduler.instance)
            .bind(with: self) { owner, _ in
                loadPhotos(owner: owner, query: "library", page: 1)
            }.disposed(by: disposeBag)

        input.loadNextPage
            .observe(on: MainScheduler.instance)
            .filter { !isLoading.value && imageItems.value.count < totalImageCount.value }
            .bind(with: self) { owner, _ in
                loadPhotos(owner: owner, query: currentSearchWord.value, page: nextPage.value)
            }.disposed(by: disposeBag)

        input.textEndTrigger
            .withLatestFrom(input.searchText)
            .distinctUntilChanged()
            .observe(on: MainScheduler.instance)
            .bind(with: self) { owner, text in
                loadPhotos(owner: owner, query: text, page: 1)
            }.disposed(by: disposeBag)

        input.selectedTheme
            .bind(with: self) { _, selectedThemeUrl in
                if selectedThemeUrl != nil {
                    submitButtonIsHidden.accept(false)
                } else {
                    submitButtonIsHidden.accept(true)
                }
            }.disposed(by: disposeBag)

        input.submitTapped
            .withLatestFrom(input.selectedTheme)
            .compactMap(\.self)
            .filter { _ in !isSaving.value }
            .bind(with: self) { owner, rawUrl in
                isSaving.accept(true)
                let useCase = owner.saveThemeUseCase
                let reportError = owner.reportError
                owner.saveTask = Task { @MainActor in
                    do {
                        try await useCase.execute(rawUrl: rawUrl)
                        isSaving.accept(false)
                        themeSavedRelay.accept(())
                    } catch {
                        guard !Task.isCancelled else { return }
                        isSaving.accept(false)
                        AppLogger.network.error("테마 이미지 저장 실패: \(String(describing: error), privacy: .public)")
                        reportError(error)
                        alertMessageRelay.accept(Self.networkErrorMessage)
                    }
                }
            }.disposed(by: disposeBag)

        return Output(
            themeImageList: imageItems.asDriver(onErrorJustReturn: []),
            isEmptyResult: isEmptyResult.asDriver(),
            buttonEnable: submitButtonIsHidden.asDriver(),
            alertMessage: alertMessageRelay.asSignal(),
            themeSaved: themeSavedRelay.asSignal(),
            isSaving: isSaving.asDriver()
        )
    }
}
