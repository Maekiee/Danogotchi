import Foundation
import RxCocoa
import RxSwift

final class VocabBookDetailViewModel: BaseViewModel {
    private let disposeBag = DisposeBag()
    private let fetchVocabsUseCase: FetchVocabsUseCase
    private let toggleSaveVocabUseCase: ToggleSaveVocabUseCase
    private let deleteVocabUseCase: DeleteVocabUseCase
    private let setActiveBookUseCase: SetActiveBookUseCase
    private let isActiveBookUseCase: IsActiveBookUseCase
    private let reportError: (Error) -> Void
    private var loadTask: Task<Void, Never>?
    let key: VocabBookKey
    var topic: BookTopic { key.topic }

    init(
        key: VocabBookKey,
        fetchVocabsUseCase: FetchVocabsUseCase,
        toggleSaveVocabUseCase: ToggleSaveVocabUseCase,
        deleteVocabUseCase: DeleteVocabUseCase,
        setActiveBookUseCase: SetActiveBookUseCase,
        isActiveBookUseCase: IsActiveBookUseCase,
        reportError: @escaping (Error) -> Void
    ) {
        self.key = key
        self.fetchVocabsUseCase = fetchVocabsUseCase
        self.toggleSaveVocabUseCase = toggleSaveVocabUseCase
        self.deleteVocabUseCase = deleteVocabUseCase
        self.setActiveBookUseCase = setActiveBookUseCase
        self.isActiveBookUseCase = isActiveBookUseCase
        self.reportError = reportError
    }

    deinit {
        loadTask?.cancel()
    }

    struct Input {
        let viewWillAppear: Observable<Void>
        let saveVocabTrigger: Observable<VocabDisplayInfo>
        let deleteVocabTrigger: Observable<Vocab>
        let startLearningTrigger: Observable<Void>
    }

    struct Output {
        let vocabList: Driver<[VocabDisplayInfo]>
        let isActiveBook: Driver<Bool>
        let isLoadingWords: Driver<Bool>
        let isLoading: Driver<Bool>
        let alertMessage: Signal<String>
    }

    func transform(input: Input) -> Output {
        let vocabList = BehaviorRelay<[VocabDisplayInfo]>(value: [])
        let isActiveBook = BehaviorRelay<Bool>(value: false)
        let isLoadingWords = BehaviorRelay<Bool>(value: false)
        let isLoading = BehaviorRelay<Bool>(value: false)
        let alertMessage = PublishRelay<String>()

        input.viewWillAppear
            .bind(with: self) { owner, _ in
                owner.loadTask?.cancel()
                isLoadingWords.accept(true)
                let useCase = owner.fetchVocabsUseCase
                let key = owner.key
                let reportError = owner.reportError
                let loaded = vocabList.value.map(\.word)
                owner.loadTask = Task { @MainActor in
                    defer { if !Task.isCancelled { isLoadingWords.accept(false) } }
                    do {
                        let items = try await useCase.execute(key: key, loaded: loaded)
                        try Task.checkCancellation()
                        vocabList.accept(items)
                    } catch {
                        guard !Task.isCancelled else { return }
                        reportError(error)
                        alertMessage.accept(String(localized: "단어를 불러오지 못했어요. 다시 시도해주세요."))
                    }
                }
            }
            .disposed(by: disposeBag)

        input.saveVocabTrigger
            .bind(with: self) { owner, item in
                let isSaved: Bool
                do {
                    isSaved = try owner.toggleSaveVocabUseCase.execute(vocab: item.word)
                } catch {
                    alertMessage.accept(String(localized: "저장하지 못했어요. 다시 시도해주세요."))
                    return
                }
                let updatedList = vocabList.value.map { info -> VocabDisplayInfo in
                    guard info.word.id == item.word.id else { return info }
                    return VocabDisplayInfo(
                        word: info.word,
                        learningCount: info.learningCount,
                        accuracy: info.accuracy,
                        isSaved: isSaved
                    )
                }
                vocabList.accept(updatedList)
            }
            .disposed(by: disposeBag)

        input.deleteVocabTrigger
            .bind(with: self) { owner, vocab in
                do {
                    try owner.deleteVocabUseCase.execute(vocab: vocab)
                    vocabList.accept(vocabList.value.filter { $0.word.id != vocab.id })
                } catch {
                    alertMessage.accept(String(localized: "삭제하지 못했어요. 다시 시도해주세요."))
                }
            }
            .disposed(by: disposeBag)

        input.startLearningTrigger
            .filter { !isLoading.value }
            .bind(with: self) { owner, _ in
                isLoading.accept(true)
                let useCase = owner.setActiveBookUseCase
                let key = owner.key
                let isActive = !isActiveBook.value
                let pendingLoad = owner.loadTask
                Task { @MainActor in
                    await pendingLoad?.value
                    let loaded = vocabList.value.map(\.word)
                    do {
                        try await useCase.execute(key: key, isActive: isActive, loaded: loaded)
                        isActiveBook.accept(isActive)
                    } catch {
                        alertMessage.accept(String(localized: "단어장 상태를 변경하거나 불러오지 못했어요. 다시 시도해주세요."))
                    }
                    isLoading.accept(false)
                }
            }
            .disposed(by: disposeBag)

        input.viewWillAppear
            .bind(with: self) { owner, _ in
                do {
                    try isActiveBook.accept(owner.isActiveBookUseCase.execute(key: owner.key))
                } catch {
                    owner.reportError(error)
                    alertMessage.accept(String(localized: "단어장 상태를 변경하거나 불러오지 못했어요. 다시 시도해주세요."))
                }
            }
            .disposed(by: disposeBag)

        return Output(
            vocabList: vocabList.asDriver(),
            isActiveBook: isActiveBook.asDriver(),
            isLoadingWords: isLoadingWords.asDriver(),
            isLoading: isLoading.asDriver(),
            alertMessage: alertMessage.asSignal()
        )
    }
}
