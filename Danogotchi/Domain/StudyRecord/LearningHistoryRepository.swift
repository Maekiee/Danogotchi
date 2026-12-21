import Foundation

protocol LearningHistoryRepository: Sendable {
    func addHistory(_ answer: QuizAnswer) throws
    func fetchAllHistory() async throws -> [LearningHistory]
    /// 가장 최근 기록, 없으면 nil
    func fetchLatestHistory() throws -> LearningHistory?
    func fetchHistory(vocabId: UUID) throws -> [LearningHistory]
    func accuracy(vocabId: UUID) throws -> Double?
    func fetchStatsRecords() async throws -> StudyStatsRecords
    /// 단어별 정답·풀이 수
    func fetchStatsByVocab() async throws -> [UUID: LearningStats]
}
