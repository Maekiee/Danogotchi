import ComposableArchitecture
import Foundation
import OSLog

extension AppDependencies {
    /// 메인 화면(탐색·펫·캘린더·학습 통계)의 클라이언트 live 값 설치
    func installMainClients(into values: inout DependencyValues) {
        let reportError = reportError
        values.exploreVocabClient = .live(
            fetchVocabsUseCase: makeFetchVocabsUseCase(),
            startQuizUseCase: makeStartQuizUseCase(),
            toggleSaveVocabUseCase: makeToggleSaveVocabUseCase(),
            observeThemeUseCase: DefaultObserveThemeUseCase(
                themeImageRepository: makeThemeImageRepository(),
                onRestoreFailed: { error in
                    AppLogger.network.failure("테마 이미지 복구 실패", error)
                }
            ),
            speechSynthesizer: speechSynthesizer,
            reportError: reportError
        )
        values.petClient = .live(
            fetchPetStateUseCase: DefaultFetchPetStateUseCase(petRepository: petRepository),
            carePetUseCase: DefaultCarePetUseCase(petRepository: petRepository, analytics: analytics),
            levelUpPetUseCase: DefaultLevelUpPetUseCase(petRepository: petRepository, analytics: analytics),
            adjustPetLevelUseCase: DefaultAdjustPetLevelUseCase(petRepository: petRepository),
            revivePetUseCase: DefaultRevivePetUseCase(petRepository: petRepository, analytics: analytics),
            makeFetchCurrentWeatherUseCase: makeFetchCurrentWeatherUseCase,
            reportError: { error in
                AppLogger.network.failure("현재 날씨 조회 실패", error)
                reportError(error)
            }
        )
        let calendarUseCase: FetchCalendarUseCase = DefaultFetchCalendarUseCase(repository: makeLearningHistoryRepository())
        values.calendarClient = CalendarClient(
            fetch: { try await calendarUseCase.execute(now: Date(), calendar: .current) },
            reportError: { error in
                AppLogger.database.failure("캘린더 조회 실패", error)
                reportError(error)
            }
        )
        let statsUseCase: FetchStudyStatsUseCase = DefaultFetchStudyStatsUseCase(
            repository: makeLearningHistoryRepository()
        )
        values.studyStatsClient = StudyStatsClient(
            fetch: { try await statsUseCase.execute(now: Date()) },
            reportError: { error in
                AppLogger.database.failure("학습 통계 조회 실패", error)
                reportError(error)
            }
        )
    }
}
