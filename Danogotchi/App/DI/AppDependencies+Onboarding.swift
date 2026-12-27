import ComposableArchitecture
import Domain
import FeatureSetup
import Foundation

extension AppDependencies {
    /// 온보딩 흐름의 클라이언트 live 값 설치
    func installOnboardingClients(into values: inout DependencyValues) {
        values.onboardingClient = .live(
            selectInterestUseCase: DefaultSelectInterestUseCase(
                setActiveBookUseCase: makeSetActiveBookUseCase(analytics: NoopAnalyticsTracker()),
                vocabBookRepository: vocabBookRepository,
                analytics: analytics
            ),
            createPetUseCase: DefaultCreatePetUseCase(
                petRepository: petRepository,
                analytics: analytics,
                makeID: UUID.init,
                now: Date.init
            ),
            fetchOnboardingProgressUseCase: makeFetchOnboardingProgressUseCase(),
            reportError: reportError
        )
    }
}
