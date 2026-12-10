import Foundation
import RxCocoa
import RxSwift

final class OnboardingInterestViewModel: BaseViewModel {
    private let disposeBag = DisposeBag()
    private let selectInterestUseCase: SelectInterestUseCase
    private var downloadTask: Task<Void, Never>?

    init(selectInterestUseCase: SelectInterestUseCase) {
        self.selectInterestUseCase = selectInterestUseCase
    }

    deinit {
        downloadTask?.cancel()
    }

    struct Input {
        let topicSelected: Observable<BookTopic>
        let nextTapped: Observable<Void>
    }

    struct Output {
        let interestItems: Driver<[OnboardingInterestItem]>
        let isNextEnabled: Driver<Bool>
        let isLoading: Driver<Bool>
        let didFinish: Signal<Void>
        let alertMessage: Signal<String>
    }

    func transform(input: Input) -> Output {
        let topics = BookTopic.allCases.filter { $0 != .myBook }
        let selectedTopic = BehaviorRelay<BookTopic?>(value: nil)
        let isLoading = BehaviorRelay<Bool>(value: false)
        let didFinish = PublishRelay<Void>()
        let alertMessage = PublishRelay<String>()

        input.topicSelected
            .filter { _ in !isLoading.value }
            .bind { topic in
                selectedTopic.accept(topic)
            }.disposed(by: disposeBag)

        let interestItems = selectedTopic
            .map { selected in
                topics.map { OnboardingInterestItem(topic: $0, isSelected: $0 == selected) }
            }

        input.nextTapped
            .withLatestFrom(selectedTopic)
            .compactMap(\.self)
            .filter { _ in !isLoading.value }
            .bind(with: self) { owner, topic in
                isLoading.accept(true)
                let useCase = owner.selectInterestUseCase
                owner.downloadTask = Task { @MainActor in
                    do {
                        try await useCase.execute(topic: topic)
                        isLoading.accept(false)
                        didFinish.accept(())
                    } catch {
                        guard !Task.isCancelled else { return }
                        isLoading.accept(false)
                        alertMessage.accept(String(localized: "단어장을 받지 못했어요. 네트워크 연결을 확인하고 다시 시도해주세요."))
                    }
                }
            }
            .disposed(by: disposeBag)

        return Output(
            interestItems: interestItems.asDriver(onErrorJustReturn: []),
            isNextEnabled: Observable.combineLatest(selectedTopic, isLoading) { $0 != nil && !$1 }
                .asDriver(onErrorJustReturn: false),
            isLoading: isLoading.asDriver(),
            didFinish: didFinish.asSignal(),
            alertMessage: alertMessage.asSignal()
        )
    }
}
