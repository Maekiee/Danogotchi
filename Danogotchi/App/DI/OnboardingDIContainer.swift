import Foundation

final class OnboardingDIContainer {
    private let dependencies: AppDependencies

    var reportError: @Sendable (Error) -> Void { dependencies.reportError }

    init(dependencies: AppDependencies) {
        self.dependencies = dependencies
    }

    var screenAspectRatio: CGFloat { dependencies.screenPixelSize.width / dependencies.screenPixelSize.height }

    func makeOnboardingProgressUseCase() -> OnboardingProgressUseCase {
        return dependencies.makeOnboardingProgressUseCase()
    }

    func makeOnboardingInterestViewModel() -> OnboardingInterestViewModel {
        return OnboardingInterestViewModel(selectInterestUseCase: DefaultSelectInterestUseCase(
            setActiveBookUseCase: dependencies.makeSetActiveBookUseCase(),
            vocabBookRepository: dependencies.vocabBookRepository
        ))
    }

    func makeSearchThemeViewModel() -> SearchThemeViewModel {
        return dependencies.makeSearchThemeViewModel()
    }

    func makePhotoThemeFeature(
        onThemeSaved: @escaping @MainActor @Sendable () -> Void,
        onClose: @escaping @MainActor @Sendable () -> Void = {}
    ) -> PhotoThemeFeature {
        return dependencies.makePhotoThemeFeature(onThemeSaved: onThemeSaved, onClose: onClose)
    }

    func makeEggSelectionViewModel() -> EggSelectionViewModel {
        return EggSelectionViewModel()
    }

    func makeOnboardingPetNameViewModel(petType: PetType) -> OnboardingPetNameViewModel {
        return OnboardingPetNameViewModel(
            createPetUseCase: DefaultCreatePetUseCase(petRepository: dependencies.petRepository),
            petType: petType
        )
    }
}
