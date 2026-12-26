import ComposableArchitecture
import Data
import Domain
import FeatureMain
import FeatureStudyStats
import Foundation
import OSLog
import Util

extension AppDependencies {
    /// 메인 화면(탐색·펫·캘린더·학습 통계)의 클라이언트 live 값 설치
    func installMainClients(into values: inout DependencyValues) {
        values.exploreVocabClient = .live(
            fetchActiveVocabsUseCase: DefaultFetchActiveVocabsUseCase(
                vocabBookRepository: vocabBookRepository,
                learningHistoryRepository: makeLearningHistoryRepository()
            ),
            observeActiveBookUseCase: makeObserveActiveBookUseCase(),
            startQuizUseCase: makeStartQuizUseCase(),
            toggleSaveVocabUseCase: makeToggleSaveVocabUseCase(),
            observeThemeUseCase: DefaultObserveThemeUseCase(
                themeImageRepository: makeThemeImageRepository(),
                onRestoreFailed: { [reportError] error in
                    AppLogger.network.failure("테마 이미지 복구 실패", error)
                    reportError(error)
                }
            ),
            speakTextUseCase: DefaultSpeakTextUseCase(speechSynthesizer: speechSynthesizer),
            observeSpeakingTextUseCase: DefaultObserveSpeakingTextUseCase(speechSynthesizer: speechSynthesizer),
            reportError: reportError
        )
        values.petClient = .live(
            fetchPetStateUseCase: DefaultFetchPetStateUseCase(petRepository: petRepository, now: Date.init),
            carePetUseCase: DefaultCarePetUseCase(petRepository: petRepository, analytics: analytics, now: Date.init),
            levelUpPetUseCase: DefaultLevelUpPetUseCase(petRepository: petRepository, analytics: analytics, now: Date.init),
            adjustPetLevelUseCase: DefaultAdjustPetLevelUseCase(petRepository: petRepository, now: Date.init),
            revivePetUseCase: DefaultRevivePetUseCase(petRepository: petRepository, analytics: analytics, now: Date.init),
            makeFetchCurrentWeatherUseCase: makeFetchCurrentWeatherUseCase,
            reportError: reportError
        )
        values.calendarClient = .live(
            fetchCalendarUseCase: DefaultFetchCalendarUseCase(repository: makeLearningHistoryRepository()),
            now: Date.init,
            reportError: reportError
        )
        values.studyStatsClient = .live(
            fetchStudyStatsUseCase: DefaultFetchStudyStatsUseCase(repository: makeLearningHistoryRepository()),
            now: Date.init,
            reportError: reportError
        )
    }

    /// 위치 제공자는 요청을 한 번에 하나만 받으므로 부를 때마다 새로 만듦
    private func makeFetchCurrentWeatherUseCase() -> FetchCurrentWeatherUseCase {
        DefaultFetchCurrentWeatherUseCase(
            locationProvider: DefaultLocationProvider(),
            weatherRepository: DefaultWeatherRepository(apiClient: apiClient)
        )
    }
}
