import ComposableArchitecture
import Domain
import FeatureQuiz
import Foundation

extension AppDependencies {
    /// 학습 흐름의 클라이언트 live 값 설치
    func installQuizClients(into values: inout DependencyValues) {
        values.quizClient = .live(
            recordQuizAnswerUseCase: DefaultRecordQuizAnswerUseCase(
                learningHistoryRepository: makeLearningHistoryRepository()
            ),
            earnExperienceUseCase: DefaultEarnExperienceUseCase(petRepository: petRepository, analytics: analytics),
            refreshStudyReminderUseCase: makeRefreshStudyReminderUseCase(),
            startQuizUseCase: makeStartQuizUseCase(),
            reportError: reportError
        )
    }
}
