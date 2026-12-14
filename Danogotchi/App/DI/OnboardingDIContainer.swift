import ComposableArchitecture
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

    /// 이 흐름의 클라이언트 live 값 설치
    func installLiveClients(into values: inout DependencyValues) {
        values.onboardingClient = .live(
            selectInterestUseCase: DefaultSelectInterestUseCase(
                // 온보딩에서는 vocab_book_toggled를 보내지 않음, interest_selected만 기록
                setActiveBookUseCase: dependencies.makeSetActiveBookUseCase(analytics: NoopAnalyticsTracker()),
                vocabBookRepository: dependencies.vocabBookRepository,
                analytics: dependencies.analytics
            ),
            createPetUseCase: DefaultCreatePetUseCase(
                petRepository: dependencies.petRepository,
                analytics: dependencies.analytics
            ),
            progressUseCase: makeOnboardingProgressUseCase(),
            reportError: reportError
        )
    }
}
