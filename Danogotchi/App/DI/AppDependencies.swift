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
    let makeFetchCurrentWeatherUseCase: @MainActor @Sendable () -> FetchCurrentWeatherUseCase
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

    func makeSetActiveBookUseCase(analytics: AnalyticsTracking? = nil) -> SetActiveBookUseCase {
        DefaultSetActiveBookUseCase(
            vocabBookRepository: vocabBookRepository,
            remoteVocabBookRepository: remoteVocabBookRepository,
            analytics: analytics ?? self.analytics
        )
    }

    func makeFetchVocabsUseCase() -> FetchVocabsUseCase {
        DefaultFetchVocabsUseCase(
            vocabBookRepository: vocabBookRepository,
            remoteVocabBookRepository: remoteVocabBookRepository,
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

    /// 온보딩·설정 공용
    func makeSearchThemeClient() -> SearchThemeClient {
        .live(
            searchThemeUseCase: DefaultSearchThemeUseCase(repository: searchThemeRepository),
            saveThemeUseCase: DefaultSaveThemeUseCase(themeImageRepository: makeThemeImageRepository(), analytics: analytics),
            reportError: reportError
        )
    }
}
