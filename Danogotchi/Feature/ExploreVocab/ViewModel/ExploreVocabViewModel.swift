import Foundation
import RxSwift
import RxCocoa

final class ExploreVocabViewModel: BaseViewModel {
    private let disposeBag = DisposeBag()
    private let fetchVocabsUseCase: FetchVocabsUseCase
    private let startQuizUseCase: StartQuizUseCase
    private let toggleSaveVocabUseCase: ToggleSaveVocabUseCase
    private let observeThemeUseCase: ObserveThemeUseCase
    private let speechSynthesizer: SpeechSynthesizing
    private let reportError: (Error) -> Void

    private var shuffledOrder: [UUID] = []

    init(
        fetchVocabsUseCase: FetchVocabsUseCase,
        startQuizUseCase: StartQuizUseCase,
        toggleSaveVocabUseCase: ToggleSaveVocabUseCase,
        observeThemeUseCase: ObserveThemeUseCase,
        speechSynthesizer: SpeechSynthesizing,
        reportError: @escaping (Error) -> Void
    ) {
        self.fetchVocabsUseCase = fetchVocabsUseCase
        self.startQuizUseCase = startQuizUseCase
        self.toggleSaveVocabUseCase = toggleSaveVocabUseCase
        self.observeThemeUseCase = observeThemeUseCase
        self.speechSynthesizer = speechSynthesizer
        self.reportError = reportError
    }

    struct Input {
        let viewWillAppear: Observable<Void>
        let startLearningTapped: Observable<Void>
        let saveVocabTrigger: Observable<VocabDisplayInfo>
        let speakTapped: Observable<String>
    }

    struct Output {
        let wordItems: Driver<[VocabDisplayInfo]>
        let startQuiz: Signal<QuizData>
        let alertMessage: Signal<String>
        let themeImageFileURL: Driver<URL?>
        let speakingText: Driver<String?>
    }

    func transform(input: Input) -> Output {
        let allWordItems = BehaviorRelay<[VocabDisplayInfo]>(value: [])
        let startQuizRelay = PublishRelay<QuizData>()
        let alertMessageRelay = PublishRelay<String>()

        let activeBookChanged = Observable.onMain { [fetchVocabsUseCase] in fetchVocabsUseCase.activeBookChanged }

        Observable.merge(activeBookChanged, input.viewWillAppear)
            .bind(with: self) { owner, _ in
                do {
                    allWordItems.accept(owner.shuffledItems(try owner.fetchVocabsUseCase.executeActive()))
                } catch {
                    owner.reportError(error)
                    alertMessageRelay.accept(String(localized: "단어를 불러오지 못했어요. 다시 시도해주세요."))
                }
            }.disposed(by: disposeBag)

        input.saveVocabTrigger
            .bind(with: self) { owner, item in
                let isSaved: Bool
                do {
                    isSaved = try owner.toggleSaveVocabUseCase.execute(vocab: item.word)
                } catch {
                    alertMessageRelay.accept(String(localized: "저장하지 못했어요. 다시 시도해주세요."))
                    return
                }
                let updatedList = allWordItems.value.map { info -> VocabDisplayInfo in
                    guard info.word.id == item.word.id else { return info }
                    return VocabDisplayInfo(
                        word: info.word,
                        learningCount: info.learningCount,
                        accuracy: info.accuracy,
                        isSaved: isSaved
                    )
                }
                allWordItems.accept(updatedList)
            }.disposed(by: disposeBag)

        input.startLearningTapped
            .bind(with: self) { owner, _ in
                do {
                    switch try owner.startQuizUseCase.execute() {
                    case .success(let quizData):
                        startQuizRelay.accept(quizData)
                    case .noWords:
                        alertMessageRelay.accept(String(localized: "학습할 단어가 없습니다."))
                    case .notEnoughWords:
                        alertMessageRelay.accept(String(localized: "최소 4개 이상의 단어가 필요합니다."))
                    }
                } catch {
                    owner.reportError(error)
                    alertMessageRelay.accept(String(localized: "학습을 시작하지 못했어요. 다시 시도해주세요."))
                }
            }.disposed(by: disposeBag)

        input.speakTapped.bind(with: self) { $0.speechSynthesizer.speak($1) }.disposed(by: disposeBag)

        return Output(
            wordItems: allWordItems.asDriver(),
            startQuiz: startQuizRelay.asSignal(),
            alertMessage: alertMessageRelay.asSignal(),
            themeImageFileURL: themeImageFileURL,
            speakingText: speakingText
        )
    }

    private var themeImageFileURL: Driver<URL?> {
        Observable.onMain { [observeThemeUseCase] in observeThemeUseCase.execute() }
            .asDriver(onErrorDriveWith: .empty())
    }

    private var speakingText: Driver<String?> {
        Observable.onMain { [speechSynthesizer] in speechSynthesizer.speakingText }
            .asDriver(onErrorDriveWith: .empty())
    }

    /// 단어 무작위 섞기, 단어 구성이 같으면 기존 순서 유지
    private func shuffledItems(_ items: [VocabDisplayInfo]) -> [VocabDisplayInfo] {
        let itemsById = Dictionary(uniqueKeysWithValues: items.map { ($0.word.id, $0) })

        if shuffledOrder.count == items.count {
            let kept = shuffledOrder.compactMap { itemsById[$0] }
            if kept.count == items.count { return kept }
        }

        let shuffled = items.shuffled()
        shuffledOrder = shuffled.map(\.word.id)
        return shuffled
    }
}
