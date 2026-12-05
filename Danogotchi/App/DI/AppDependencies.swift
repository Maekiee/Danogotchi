import Foundation
import UIKit

/// 앱 스코프 공유 인스턴스, 상태를 가진 리포지토리만 공유
struct AppDependencies {
    let screenPixelSize: CGSize
    let coreDataStack: CoreDataStack
    let apiClient: ApiClient
    let speechSynthesizer: SpeechSynthesizing
    let themeImageStorage: ImageFileStorage
    let userSettingsRepository: UserSettingsRepository
    let vocabBookRepository: VocabBookRepository
    let petRepository: PetRepository
    let appearanceApplier: AppearanceApplying
    let reportError: @Sendable (Error) -> Void
}

// MARK: - 여러 기능이 함께 쓰는 조립 — 중복을 막기 위해 한 곳에만 둔다
extension AppDependencies {
    func makeVocabRepository() -> VocabRepository {
        return DefaultVocabRepository(context: coreDataStack.viewContext)
    }

    func makeLearningHistoryRepository() -> LearningHistoryRepository {
        return DefaultLearningHistoryRepository(context: coreDataStack.viewContext)
    }

    func makeThemeImageRepository() -> ThemeImageRepository {
        return DefaultThemeImageRepository(
            apiClient: apiClient,
            storage: themeImageStorage,
            userSettings: userSettingsRepository,
            targetPixelSize: screenPixelSize
        )
    }

    func makeStudyReminderUseCase() -> StudyReminderUseCase {
        return DefaultStudyReminderUseCase(
            userSettings: userSettingsRepository,
            learningHistoryRepository: makeLearningHistoryRepository(),
            scheduler: LocalNotificationScheduler()
        )
    }

    func makeAppearanceModeUseCase() -> AppearanceModeUseCase {
        return DefaultAppearanceModeUseCase(userSettings: userSettingsRepository, applier: appearanceApplier)
    }

    func makeOnboardingProgressUseCase() -> OnboardingProgressUseCase {
        return DefaultOnboardingProgressUseCase(
            userSettings: userSettingsRepository,
            petRepository: petRepository
        )
    }

    func makeStartQuizUseCase() -> StartQuizUseCase {
        return DefaultStartQuizUseCase(
            vocabBookRepository: vocabBookRepository,
            learningHistoryRepository: makeLearningHistoryRepository()
        )
    }

    func makeRemoteVocabBookRepository() -> RemoteVocabBookRepository {
        #if DEBUG
        if let repository = UITestingSupport.makeRemoteVocabBookRepositoryIfRequested() { return repository }
        #endif
        return FirestoreVocabBookRepository()
    }

    func makeSetActiveBookUseCase() -> SetActiveBookUseCase {
        return DefaultSetActiveBookUseCase(
            vocabBookRepository: vocabBookRepository,
            remoteVocabBookRepository: makeRemoteVocabBookRepository()
        )
    }

    func makeFetchVocabsUseCase() -> FetchVocabsUseCase {
        return DefaultFetchVocabsUseCase(
            vocabBookRepository: vocabBookRepository,
            remoteVocabBookRepository: makeRemoteVocabBookRepository(),
            learningHistoryRepository: makeLearningHistoryRepository()
        )
    }

    func makeToggleSaveVocabUseCase() -> ToggleSaveVocabUseCase {
        return DefaultToggleSaveVocabUseCase(
            vocabBookRepository: vocabBookRepository,
            vocabRepository: makeVocabRepository()
        )
    }

    private func makeSearchThemeRepository() -> SearchThemeRepository {
        #if DEBUG
        if let repository = UITestingSupport.makeSearchThemeRepositoryIfRequested() { return repository }
        #endif
        return DefaultSearchThemeRepository(apiClient: apiClient)
    }

    func makeSearchThemeViewModel() -> SearchThemeViewModel {
        return SearchThemeViewModel(
            searchThemeUseCase: DefaultSearchThemeUseCase(repository: makeSearchThemeRepository()),
            saveThemeUseCase: DefaultSaveThemeUseCase(themeImageRepository: makeThemeImageRepository()),
            reportError: reportError
        )
    }

    func makePhotoThemeFeature(
        onThemeSaved: @escaping @MainActor @Sendable () -> Void,
        onClose: @escaping @MainActor @Sendable () -> Void = {}
    ) -> PhotoThemeFeature {
        return PhotoThemeFeature(
            savePhotoThemeUseCase: DefaultSavePhotoThemeUseCase(themeImageRepository: makeThemeImageRepository()),
            reportError: reportError,
            previewPixelSize: Int(screenPixelSize.height),
            onThemeSaved: onThemeSaved,
            onClose: onClose
        )
    }
}
