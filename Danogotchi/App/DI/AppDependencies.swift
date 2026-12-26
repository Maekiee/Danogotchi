import Core
import Data
import Domain
import Foundation

/// 앱 스코프 공유 인스턴스, 상태를 가진 리포지토리와 외부 경계만 공유
@MainActor
struct AppDependencies {
    let screenSize: ScreenSize
    let coreDataStack: CoreDataStack
    let apiClient: ApiClient
    let speechSynthesizer: SpeechSynthesizing
    let themeImageStorage: ImageFileStorage
    let userSettingsRepository: UserSettingsRepository
    let vocabBookRepository: VocabBookRepository
    let petRepository: PetRepository
    let remoteVocabBookRepository: RemoteVocabBookRepository
    let searchThemeRepository: SearchThemeRepository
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
            targetPixelSize: { [screenSize] in screenSize.pixels }
        )
    }

    func makeRefreshStudyReminderUseCase() -> RefreshStudyReminderUseCase {
        DefaultRefreshStudyReminderUseCase(
            userSettings: userSettingsRepository,
            learningHistoryRepository: makeLearningHistoryRepository(),
            scheduler: DefaultLocalNotificationScheduler(),
            now: Date.init
        )
    }

    func makeFetchOnboardingProgressUseCase() -> FetchOnboardingProgressUseCase {
        DefaultFetchOnboardingProgressUseCase(
            userSettings: userSettingsRepository,
            petRepository: petRepository
        )
    }

    func makeStartQuizUseCase() -> StartQuizUseCase {
        DefaultStartQuizUseCase(
            vocabBookRepository: vocabBookRepository,
            learningHistoryRepository: makeLearningHistoryRepository(),
            analytics: analytics,
            makeRandomNumberGenerator: { SystemRandomNumberGenerator() }
        )
    }

    func makeSetActiveBookUseCase(analytics: AnalyticsTracking? = nil) -> SetActiveBookUseCase {
        DefaultSetActiveBookUseCase(
            vocabBookRepository: vocabBookRepository,
            remoteVocabBookRepository: remoteVocabBookRepository,
            analytics: analytics ?? self.analytics
        )
    }

    func makeObserveActiveBookUseCase() -> ObserveActiveBookUseCase {
        DefaultObserveActiveBookUseCase(vocabBookRepository: vocabBookRepository)
    }

    func makeToggleSaveVocabUseCase() -> ToggleSaveVocabUseCase {
        DefaultToggleSaveVocabUseCase(
            vocabBookRepository: vocabBookRepository,
            vocabRepository: makeVocabRepository(),
            analytics: analytics,
            makeID: UUID.init,
            now: Date.init
        )
    }
}
