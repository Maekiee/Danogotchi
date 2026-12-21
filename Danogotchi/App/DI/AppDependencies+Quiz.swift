import ComposableArchitecture
import Foundation

extension AppDependencies {
    /// 학습 흐름의 클라이언트 live 값 설치
    func installQuizClients(into values: inout DependencyValues) {
        var wrappedUseCase: EarnExperienceUseCase = DefaultEarnExperienceUseCase(
            learningHistoryRepository: makeLearningHistoryRepository(),
            petRepository: petRepository,
            analytics: analytics
        )
        #if DEBUG
            wrappedUseCase = UITestingSupport.wrapEarnExperienceUseCaseIfRequested(wrappedUseCase)
        #endif
        let earnExperienceUseCase = wrappedUseCase
        let studyReminderUseCase = makeStudyReminderUseCase()
        let startQuizUseCase = makeStartQuizUseCase()
        values.quizClient = QuizClient(
            record: { try earnExperienceUseCase.record($0) },
            commit: { try earnExperienceUseCase.commit(earned: $0, correct: $1, total: $2) },
            refreshReminder: { try studyReminderUseCase.refresh() },
            startQuiz: { try await startQuizUseCase.execute() },
            reportError: reportError
        )
    }
}
