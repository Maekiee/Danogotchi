import Foundation

final class OnboardingDIContainer {
    private let dependencies: AppDependencies

    var reportError: @Sendable (Error) -> Void { dependencies.reportError }

    init(dependencies: AppDependencies) {
        self.dependencies = dependencies
    }

    var screenAspectRatio: CGFloat { dependencies.screenPixelSize.width / dependencies.screenPixelSize.height }

    func makeOnboardingProgressUseCase() -> OnboardingProgressUseCase {
        dependencies.makeOnboardingProgressUseCase()
    }

    func makeOnboardingInterestViewModel() -> OnboardingInterestViewModel {
        OnboardingInterestViewModel(selectInterestUseCase: DefaultSelectInterestUseCase(
            // 온보딩에서는 vocab_book_toggled를 보내지 않음, interest_selected만 기록
            setActiveBookUseCase: DefaultSetActiveBookUseCase(
                vocabBookRepository: dependencies.vocabBookRepository,
                remoteVocabBookRepository: dependencies.makeRemoteVocabBookRepository(),
                analytics: NoopAnalyticsTracker()
            ),
            vocabBookRepository: dependencies.vocabBookRepository,
            analytics: dependencies.analytics
        ))
    }

    func makeSearchThemeViewModel() -> SearchThemeViewModel {
        dependencies.makeSearchThemeViewModel()
    }

    func makePhotoThemeFeature(
        onThemeSaved: @escaping @MainActor @Sendable () -> Void,
        onClose: @escaping @MainActor @Sendable () -> Void = {}
    ) -> PhotoThemeFeature {
        dependencies.makePhotoThemeFeature(onThemeSaved: onThemeSaved, onClose: onClose)
    }

    func makeEggSelectionViewModel() -> EggSelectionViewModel {
        EggSelectionViewModel()
    }

    func makeOnboardingPetNameViewModel(petType: PetType) -> OnboardingPetNameViewModel {
        OnboardingPetNameViewModel(
            createPetUseCase: DefaultCreatePetUseCase(
                petRepository: dependencies.petRepository,
                analytics: dependencies.analytics
            ),
            petType: petType
        )
    }
}
