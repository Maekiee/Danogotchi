import ComposableArchitecture
import Foundation
import OSLog

final class MainDIContainer {
    private let dependencies: AppDependencies

    init(dependencies: AppDependencies) {
        self.dependencies = dependencies
    }

    var backgroundMaxPixelSize: Int { Int(dependencies.screenPixelSize.height) }

    // MARK: - 자식 기능 컨테이너

    func makeLibraryDIContainer() -> LibraryDIContainer {
        LibraryDIContainer(dependencies: dependencies)
    }

    func makeSettingDIContainer() -> SettingDIContainer {
        SettingDIContainer(dependencies: dependencies)
    }

    func makeQuizDIContainer() -> QuizDIContainer {
        QuizDIContainer(dependencies: dependencies)
    }

    // MARK: - Explore

    func makeExploreVocabViewModel() -> ExploreVocabViewModel {
        ExploreVocabViewModel(
            fetchVocabsUseCase: dependencies.makeFetchVocabsUseCase(),
            startQuizUseCase: dependencies.makeStartQuizUseCase(),
            toggleSaveVocabUseCase: dependencies.makeToggleSaveVocabUseCase(),
            observeThemeUseCase: DefaultObserveThemeUseCase(
                themeImageRepository: dependencies.makeThemeImageRepository(),
                onRestoreFailed: { error in
                    AppLogger.network.error("테마 이미지 복구 실패: \(String(describing: error), privacy: .public)")
                }
            ),
            speechSynthesizer: dependencies.speechSynthesizer,
            reportError: dependencies.reportError
        )
    }

    // MARK: - Pet

    private func makeFetchCurrentWeatherUseCase() -> FetchCurrentWeatherUseCase {
        #if DEBUG
            if let useCase = UITestingSupport.makeFetchCurrentWeatherUseCaseIfRequested() { return useCase }
        #endif
        return DefaultFetchCurrentWeatherUseCase(
            locationProvider: DeviceLocationProvider(),
            weatherRepository: DefaultWeatherRepository(apiClient: dependencies.apiClient)
        )
    }

    // MARK: - 캘린더·학습 통계

    /// 이 흐름의 클라이언트 live 값 설치
    func installLiveClients(into values: inout DependencyValues) {
        let reportError = dependencies.reportError
        let petRepository = dependencies.petRepository
        let analytics = dependencies.analytics
        values.petClient = .live(
            fetchPetStateUseCase: DefaultFetchPetStateUseCase(petRepository: petRepository),
            carePetUseCase: DefaultCarePetUseCase(petRepository: petRepository, analytics: analytics),
            levelUpPetUseCase: DefaultLevelUpPetUseCase(petRepository: petRepository, analytics: analytics),
            adjustPetLevelUseCase: DefaultAdjustPetLevelUseCase(petRepository: petRepository),
            revivePetUseCase: DefaultRevivePetUseCase(petRepository: petRepository, analytics: analytics),
            makeFetchCurrentWeatherUseCase: { self.makeFetchCurrentWeatherUseCase() },
            reportError: { error in
                AppLogger.network.error("현재 날씨 조회 실패: \(String(describing: error), privacy: .public)")
                reportError(error)
            }
        )
        let calendarUseCase: FetchCalendarUseCase = DefaultFetchCalendarUseCase(repository: makeStatsHistoryRepository())
        values.calendarClient = CalendarClient(
            fetch: { try await calendarUseCase.execute(now: Date(), calendar: .current) },
            reportError: { error in
                AppLogger.database.error("캘린더 조회 실패: \(String(describing: error), privacy: .public)")
                reportError(error)
            }
        )
        let statsUseCase: FetchStudyStatsUseCase = DefaultFetchStudyStatsUseCase(repository: makeStatsHistoryRepository())
        values.studyStatsClient = StudyStatsClient(
            fetch: { try await statsUseCase.execute(now: Date()) },
            reportError: { error in
                AppLogger.database.error("학습 통계 조회 실패: \(String(describing: error), privacy: .public)")
                reportError(error)
            }
        )
    }

    /// 캘린더·학습 통계 공용 기록 저장소, 클라이언트마다 전용 읽기 context 사용
    private func makeStatsHistoryRepository() -> LearningHistoryRepository {
        DefaultLearningHistoryRepository(
            context: dependencies.coreDataStack.viewContext,
            statsContext: dependencies.coreDataStack.newBackgroundContext()
        )
    }
}
