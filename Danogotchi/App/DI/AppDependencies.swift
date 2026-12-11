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
    let analytics: AnalyticsTracking
    let reportError: @Sendable (Error) -> Void
}

// MARK: - 여러 기능이 함께 쓰는 조립 — 중복을 막기 위해 한 곳에만 둔다

extension AppDependencies {
    func makeVocabRepository() -> VocabRepository {
        DefaultVocabRepository(context: coreDataStack.viewContext)
    }

    func makeLearningHistoryRepository() -> LearningHistoryRepository {
        DefaultLearningHistoryRepository(context: coreDataStack.viewContext)
    }

    func makeThemeImageRepository() -> ThemeImageRepository {
        DefaultThemeImageRepository(
            apiClient: apiClient,
            storage: themeImageStorage,
            userSettings: userSettingsRepository,
            targetPixelSize: screenPixelSize
        )
    }

    func makeStudyReminderUseCase() -> StudyReminderUseCase {
        DefaultStudyReminderUseCase(
            userSettings: userSettingsRepository,
            learningHistoryRepository: makeLearningHistoryRepository(),
            scheduler: LocalNotificationScheduler(),
            analytics: analytics
        )
    }

    func makeAppearanceModeUseCase() -> AppearanceModeUseCase {
        DefaultAppearanceModeUseCase(userSettings: userSettingsRepository, applier: appearanceApplier, analytics: analytics)
    }

    func makeOnboardingProgressUseCase() -> OnboardingProgressUseCase {
        DefaultOnboardingProgressUseCase(
            userSettings: userSettingsRepository,
            petRepository: petRepository
        )
    }

    func makeStartQuizUseCase() -> StartQuizUseCase {
        DefaultStartQuizUseCase(
            vocabBookRepository: vocabBookRepository,
            learningHistoryRepository: makeLearningHistoryRepository(),
            analytics: analytics
        )
    }

    func makeRemoteVocabBookRepository() -> RemoteVocabBookRepository {
        #if DEBUG
            if let repository = UITestingSupport.makeRemoteVocabBookRepositoryIfRequested() { return repository }
        #endif
        return FirestoreVocabBookRepository()
    }

    func makeSetActiveBookUseCase(analytics: AnalyticsTracking? = nil) -> SetActiveBookUseCase {
        DefaultSetActiveBookUseCase(
            vocabBookRepository: vocabBookRepository,
            remoteVocabBookRepository: makeRemoteVocabBookRepository(),
            analytics: analytics ?? self.analytics
        )
    }

    func makeFetchVocabsUseCase() -> FetchVocabsUseCase {
        DefaultFetchVocabsUseCase(
            vocabBookRepository: vocabBookRepository,
            remoteVocabBookRepository: makeRemoteVocabBookRepository(),
            learningHistoryRepository: makeLearningHistoryRepository()
        )
    }

    func makeToggleSaveVocabUseCase() -> ToggleSaveVocabUseCase {
        DefaultToggleSaveVocabUseCase(
            vocabBookRepository: vocabBookRepository,
            vocabRepository: makeVocabRepository(),
            analytics: analytics
        )
    }

    private func makeSearchThemeRepository() -> SearchThemeRepository {
        #if DEBUG
            if let repository = UITestingSupport.makeSearchThemeRepositoryIfRequested() { return repository }
        #endif
        return DefaultSearchThemeRepository(apiClient: apiClient)
    }

    func makeSearchThemeViewModel() -> SearchThemeViewModel {
        SearchThemeViewModel(
            searchThemeUseCase: DefaultSearchThemeUseCase(repository: makeSearchThemeRepository()),
            saveThemeUseCase: DefaultSaveThemeUseCase(themeImageRepository: makeThemeImageRepository(), analytics: analytics),
            reportError: reportError
        )
    }

    func makePhotoThemeFeature(
        onThemeSaved: @escaping @MainActor @Sendable () -> Void,
        onClose: @escaping @MainActor @Sendable () -> Void = {}
    ) -> PhotoThemeFeature {
        PhotoThemeFeature(
            savePhotoThemeUseCase: DefaultSavePhotoThemeUseCase(
                themeImageRepository: makeThemeImageRepository(),
                analytics: analytics
            ),
            reportError: reportError,
            previewPixelSize: Int(screenPixelSize.height),
            onThemeSaved: onThemeSaved,
            onClose: onClose
        )
    }
}
