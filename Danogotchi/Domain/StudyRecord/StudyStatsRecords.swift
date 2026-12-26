import Foundation

public struct StudyStatsRecords: Sendable {
    public let histories: [LearningHistory]
    let sessions: [QuizSession]

    public init(histories: [LearningHistory], sessions: [QuizSession]) {
        self.histories = histories
        self.sessions = sessions
    }
}
