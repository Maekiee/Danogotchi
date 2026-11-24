import Foundation
import OSLog

final class MainDIContainer {
    private let dependencies: AppDependencies

    init(dependencies: AppDependencies) {
        self.dependencies = dependencies
    }

    /// 탐색 배경 디코딩 상한 — 화면 세로 픽셀 이상은 필요 없다
    var backgroundMaxPixelSize: Int { Int(dependencies.screenPixelSize.height) }

    // MARK: - 자식 기능 컨테이너
    func makeLibraryDIContainer() -> LibraryDIContainer {
        return LibraryDIContainer(dependencies: dependencies)
    }

    func makeSettingDIContainer() -> SettingDIContainer {
        return SettingDIContainer(dependencies: dependencies)
    }

    func makeQuizDIContainer() -> QuizDIContainer {
        return QuizDIContainer(dependencies: dependencies)
    }

    // MARK: - Explore
    func makeExploreVocabViewModel() -> ExploreVocabViewModel {
        return ExploreVocabViewModel(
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

    // MARK: - Character
    func makeCharacterViewModel() -> CharacterViewModel {
        let petRepository = dependencies.petRepository
        return CharacterViewModel(
            fetchPetStateUseCase: DefaultFetchPetStateUseCase(petRepository: petRepository),
            carePetUseCase: DefaultCarePetUseCase(petRepository: petRepository),
            levelUpPetUseCase: DefaultLevelUpPetUseCase(petRepository: petRepository),
            // dev 빌드 테스트 버튼용 — 요구 경험치를 건너뛴다
            adjustPetLevelUseCase: DefaultAdjustPetLevelUseCase(petRepository: petRepository),
            revivePetUseCase: DefaultRevivePetUseCase(petRepository: petRepository),
            fetchCurrentWeatherUseCase: makeFetchCurrentWeatherUseCase(),
            reportError: dependencies.reportError
        )
    }

    private func makeFetchCurrentWeatherUseCase() -> FetchCurrentWeatherUseCase {
        #if DEBUG
        if let useCase = UITestingSupport.makeFetchCurrentWeatherUseCaseIfRequested() { return useCase }
        #endif
        return DefaultFetchCurrentWeatherUseCase(
            locationProvider: DeviceLocationProvider(),
            weatherRepository: DefaultWeatherRepository(apiClient: dependencies.apiClient)
        )
    }

    // MARK: - StudyStats
    func makeStudyStatsFeature(
        onClose: @escaping @MainActor @Sendable () -> Void,
        onNavigate: @escaping @MainActor @Sendable (StudyStatsDestination) -> Void
    ) -> StudyStatsFeature {
        #if DEBUG
        if let feature = UITestingSupport.makeStudyStatsFeatureIfRequested(onClose: onClose, onNavigate: onNavigate) {
            return feature
        }
        #endif
        let useCase: FetchStudyStatsUseCase = DefaultFetchStudyStatsUseCase(repository: makeStatsHistoryRepository())
        return StudyStatsFeature(
            fetch: { now, calendar in
                try await useCase.execute(now: now, calendar: calendar)
            },
            reportError: { [reportError = dependencies.reportError] error in
                AppLogger.database.error("학습 통계 조회 실패: \(String(describing: error), privacy: .public)")
                reportError(error)
            },
            onClose: onClose,
            onNavigate: onNavigate
        )
    }
    
    // MARK: 캘린더
    func makeCalendarFeature(
        onClose: @escaping @MainActor @Sendable () -> Void,
        onNavigate: @escaping @MainActor @Sendable (StudyStatsDestination) -> Void
    ) -> CalendarFeature {
        #if DEBUG
        if let feature = UITestingSupport.makeCalendarFeatureIfRequested(onClose: onClose, onNavigate: onNavigate) {
            return feature
        }
        #endif
        let useCase: FetchCalendarUseCase = DefaultFetchCalendarUseCase(repository: makeStatsHistoryRepository())
        return CalendarFeature(
            fetch: { now, calendar in try await useCase.execute(now: now, calendar: calendar) },
            reportError: { [reportError = dependencies.reportError] error in
                AppLogger.database.error("캘린더 조회 실패: \(String(describing: error), privacy: .public)")
                reportError(error)
            },
            onClose: onClose,
            onNavigate: onNavigate
        )
    }

    // 캘린더·학습 통계 공용 — 화면마다 전용 읽기 context를 둔다
    private func makeStatsHistoryRepository() -> LearningHistoryRepository {
        return DefaultLearningHistoryRepository(
            context: dependencies.coreDataStack.viewContext,
            statsContext: dependencies.coreDataStack.newBackgroundContext()
        )
    }
}
