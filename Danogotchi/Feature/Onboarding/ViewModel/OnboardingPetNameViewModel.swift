import Foundation
import RxSwift
import RxCocoa

final class OnboardingPetNameViewModel: BaseViewModel {
    private let disposeBag = DisposeBag()
    private let createPetUseCase: CreatePetUseCase
    private let petType: PetType

    init(createPetUseCase: CreatePetUseCase, petType: PetType) {
        self.createPetUseCase = createPetUseCase
        self.petType = petType
    }

    struct Input {
        let nameText: Observable<String>
        let doneTapped: Observable<Void>
    }

    struct Output {
        let errorMessage: Driver<String?>
        let isDoneEnabled: Driver<Bool>
        let didCreatePet: Signal<Void>
        let alertMessage: Signal<String>
    }

    func transform(input: Input) -> Output {
        let errorMessage = BehaviorRelay<String?>(value: nil)
        let isDoneEnabled = BehaviorRelay<Bool>(value: false)
        let validName = BehaviorRelay<String?>(value: nil)
        let didCreatePet = PublishRelay<Void>()
        let alertMessage = PublishRelay<String>()

        input.nameText
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .bind { name in
                if name.isEmpty {
                    errorMessage.accept(nil)
                    isDoneEnabled.accept(false)
                    validName.accept(nil)
                } else if name.count > 10 {
                    errorMessage.accept(String(localized: "이름은 \(10)자까지 지을 수 있어요"))
                    isDoneEnabled.accept(false)
                    validName.accept(nil)
                } else {
                    errorMessage.accept(nil)
                    isDoneEnabled.accept(true)
                    validName.accept(name)
                }
            }
            .disposed(by: disposeBag)

        input.doneTapped
            .withLatestFrom(validName)
            .compactMap { $0 }
            .bind(with: self) { owner, name in
                do {
                    guard try owner.createPetUseCase.execute(type: owner.petType, name: name) != nil else {
                        throw PersistenceError.entityNotFound
                    }
                    didCreatePet.accept(())
                } catch {
                    alertMessage.accept(String(localized: "잠시 후 다시 시도해주세요"))
                }
            }.disposed(by: disposeBag)

        return Output(
            errorMessage: errorMessage.asDriver(),
            isDoneEnabled: isDoneEnabled.asDriver(),
            didCreatePet: didCreatePet.asSignal(),
            alertMessage: alertMessage.asSignal()
        )
    }
}
