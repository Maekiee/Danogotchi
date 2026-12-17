import ComposableArchitecture
import Foundation

/// 학습 흐름의 클라이언트 조립
@MainActor
final class QuizDIContainer {
    private let dependencies: AppDependencies

    init(dependencies: AppDependencies) {
        self.dependencies = dependencies
    }

    /// 이 흐름의 클라이언트 live 값 설치
    func installLiveClients(into values: inout DependencyValues) {
        var wrappedUseCase: EarnExperienceUseCase = DefaultEarnExperienceUseCase(
            learningHistoryRepository: dependencies.makeLearningHistoryRepository(),
            petRepository: dependencies.petRepository,
            analytics: dependencies.analytics
        )
        #if DEBUG
            wrappedUseCase = UITestingSupport.wrapEarnExperienceUseCaseIfRequested(wrappedUseCase)
        #endif
        let earnExperienceUseCase = wrappedUseCase
        let studyReminderUseCase = dependencies.makeStudyReminderUseCase()
        let startQuizUseCase = dependencies.makeStartQuizUseCase()
        values.quizClient = QuizClient(
            record: { try earnExperienceUseCase.record($0) },
            commit: { try earnExperienceUseCase.commit(earned: $0, correct: $1, total: $2) },
            refreshReminder: { try studyReminderUseCase.refresh() },
            startQuiz: { try await startQuizUseCase.execute() },
            reportError: dependencies.reportError
        )
    }
}
