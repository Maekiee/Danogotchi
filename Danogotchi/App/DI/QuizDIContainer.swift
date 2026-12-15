import ComposableArchitecture
import Foundation

/// 퀴즈 화면 조립, 재시작마다 바뀌는 quizData는 팩토리 인자로 전달
final class QuizDIContainer {
    private let dependencies: AppDependencies

    var reportError: @Sendable (Error) -> Void { dependencies.reportError }

    init(dependencies: AppDependencies) {
        self.dependencies = dependencies
    }

    /// 이 흐름의 클라이언트 live 값 설치
    func installLiveClients(into _: inout DependencyValues) {}

    func makeQuizViewModel(quizData: QuizData) -> QuizViewModel {
        var earnExperienceUseCase: EarnExperienceUseCase = DefaultEarnExperienceUseCase(
            learningHistoryRepository: dependencies.makeLearningHistoryRepository(),
            petRepository: dependencies.petRepository,
            analytics: dependencies.analytics
        )
        #if DEBUG
            earnExperienceUseCase = UITestingSupport.wrapEarnExperienceUseCaseIfRequested(earnExperienceUseCase)
        #endif
        return QuizViewModel(
            earnExperienceUseCase: earnExperienceUseCase,
            studyReminderUseCase: dependencies.makeStudyReminderUseCase(),
            quizData: quizData,
            reportError: dependencies.reportError
        )
    }

    func makeCompleteQuizViewModel(result: QuizResult) -> CompleteQuizViewModel {
        CompleteQuizViewModel(result: result)
    }

    func makeStartQuizUseCase() -> StartQuizUseCase {
        dependencies.makeStartQuizUseCase()
    }
}
