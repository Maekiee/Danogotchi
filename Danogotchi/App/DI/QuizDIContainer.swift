import Foundation

/// quizData는 재시작마다 바뀌므로 컨테이너 스코프가 아니라 팩토리 인자로 받는다
final class QuizDIContainer {
    private let dependencies: AppDependencies

    var reportError: @Sendable (Error) -> Void { dependencies.reportError }

    init(dependencies: AppDependencies) {
        self.dependencies = dependencies
    }

    func makeQuizViewModel(quizData: QuizData) -> QuizViewModel {
        var earnExperienceUseCase: EarnExperienceUseCase = DefaultEarnExperienceUseCase(
            learningHistoryRepository: dependencies.makeLearningHistoryRepository(),
            petRepository: dependencies.petRepository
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
        return CompleteQuizViewModel(result: result)
    }

    func makeStartQuizUseCase() -> StartQuizUseCase {
        return dependencies.makeStartQuizUseCase()
    }
}
