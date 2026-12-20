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
    func fetchAnswerCounts() async throws -> [UUID: LearningStats]
}

extension LearningHistoryRepository {
    /// 단어별 집계, 전체 기록을 훑으므로 메인 밖에서 실행
    @concurrent func fetchStatsByVocab() async throws -> [UUID: LearningStats] {
        try await fetchAnswerCounts()
    }
}
