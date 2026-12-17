import ComposableArchitecture
import Foundation

/// viewContext 저장소를 쓰므로 모두 메인에서 실행
@DependencyClient
struct QuizClient {
    /// 답안 하나를 저장하고 얻은 경험치를 돌려준다
    var record: @MainActor @Sendable (_ answer: QuizAnswer) throws -> Int
    var commit: @MainActor @Sendable (_ earned: Int, _ correct: Int, _ total: Int) throws -> ExperienceGain
    var refreshReminder: @MainActor @Sendable () throws -> Void
    var startQuiz: @MainActor @Sendable () async throws -> StartQuizResult
    var reportError: @Sendable (_ error: Error) -> Void
}

extension QuizClient: TestDependencyKey {
    static let testValue = Self()
}

extension DependencyValues {
    var quizClient: QuizClient {
        get { self[QuizClient.self] }
        set { self[QuizClient.self] = newValue }
    }
}
