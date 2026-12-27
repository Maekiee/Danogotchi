import ComposableArchitecture
import Domain
import Foundation

/// viewContext 저장소를 쓰므로 모두 메인에서 실행
@DependencyClient
public struct QuizClient: Sendable {
    public var record: @MainActor @Sendable (_ answer: QuizAnswer) throws -> Int
    var commit: @MainActor @Sendable (_ earned: Int, _ correct: Int, _ total: Int) throws -> ExperienceGain
    var refreshReminder: @MainActor @Sendable () throws -> Void
    var startQuiz: @MainActor @Sendable () async throws -> StartQuizResult
    var reportError: @Sendable (_ error: Error) -> Void
}

extension QuizClient: TestDependencyKey {
    public static let testValue = Self()
}

extension QuizClient {
    public static func live(
        recordQuizAnswerUseCase: RecordQuizAnswerUseCase,
        earnExperienceUseCase: EarnExperienceUseCase,
        refreshStudyReminderUseCase: RefreshStudyReminderUseCase,
        startQuizUseCase: StartQuizUseCase,
        reportError: @escaping @Sendable (Error) -> Void
    ) -> Self {
        Self(
            record: { try recordQuizAnswerUseCase.execute(answer: $0) },
            commit: { try earnExperienceUseCase.execute(earned: $0, correct: $1, total: $2) },
            refreshReminder: { try refreshStudyReminderUseCase.execute() },
            startQuiz: { try await startQuizUseCase.execute() },
            reportError: reportError
        )
    }
}

extension DependencyValues {
    public var quizClient: QuizClient {
        get { self[QuizClient.self] }
        set { self[QuizClient.self] = newValue }
    }
}
