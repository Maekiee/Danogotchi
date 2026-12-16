import Foundation

protocol LearningHistoryRepository: Sendable {
    func addHistory(_ answer: QuizAnswer) throws
    func fetchAllHistory() throws -> [LearningHistory]
    func fetchHistory(vocabId: UUID) throws -> [LearningHistory]
    func accuracy(vocabId: UUID) throws -> Double?
    func fetchStatsRecords() async throws -> StudyStatsRecords
}
