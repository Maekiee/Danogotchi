#if DEBUG
    import Domain
    import Foundation
    import IssueReporting

    struct MockLearningHistoryRepository: LearningHistoryRepository {
        var addHistoryHandler: @Sendable (QuizAnswer) throws -> Void = { _ in
            reportIssue("LearningHistoryRepository.addHistory is unimplemented")
            throw UnimplementedError()
        }

        var fetchAllHistoryHandler: @Sendable () async throws -> [LearningHistory] = {
            reportIssue("LearningHistoryRepository.fetchAllHistory is unimplemented")
            throw UnimplementedError()
        }

        var fetchLatestHistoryHandler: @Sendable () throws -> LearningHistory? = {
            reportIssue("LearningHistoryRepository.fetchLatestHistory is unimplemented")
            throw UnimplementedError()
        }

        var fetchHistoryHandler: @Sendable (UUID) throws -> [LearningHistory] = { _ in
            reportIssue("LearningHistoryRepository.fetchHistory is unimplemented")
            throw UnimplementedError()
        }

        var fetchStatsRecordsHandler: @Sendable () async throws -> StudyStatsRecords = {
            reportIssue("LearningHistoryRepository.fetchStatsRecords is unimplemented")
            throw UnimplementedError()
        }

        var fetchStatsByVocabHandler: @Sendable () async throws -> [UUID: LearningStats] = {
            reportIssue("LearningHistoryRepository.fetchStatsByVocab is unimplemented")
            throw UnimplementedError()
        }

        func addHistory(_ answer: QuizAnswer) throws {
            try addHistoryHandler(answer)
        }

        func fetchAllHistory() async throws -> [LearningHistory] {
            try await fetchAllHistoryHandler()
        }

        func fetchLatestHistory() throws -> LearningHistory? {
            try fetchLatestHistoryHandler()
        }

        func fetchHistory(vocabId: UUID) throws -> [LearningHistory] {
            try fetchHistoryHandler(vocabId)
        }

        func fetchStatsRecords() async throws -> StudyStatsRecords {
            try await fetchStatsRecordsHandler()
        }

        func fetchStatsByVocab() async throws -> [UUID: LearningStats] {
            try await fetchStatsByVocabHandler()
        }
    }
#endif
