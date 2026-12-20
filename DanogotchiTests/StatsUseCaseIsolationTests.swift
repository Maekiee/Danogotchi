import ComposableArchitecture
@testable import Danogotchi
import Foundation
import Testing

/// 전체 학습 이력을 훑는 계산이 메인에서 불려도 화면을 막지 않는지 본다
@MainActor
final class StatsUseCaseIsolationTests {
    @Test func calendarRunsOffMainWhenCalledFromMain() async throws {
        let repository = ThreadRecordingHistoryRepository()
        _ = try await DefaultFetchCalendarUseCase(repository: repository).execute(now: testBase, calendar: .current)
        #expect(repository.ranOnMain.value == false)
    }

    @Test func studyStatsRunsOffMainWhenCalledFromMain() async throws {
        let repository = ThreadRecordingHistoryRepository()
        _ = try await DefaultFetchStudyStatsUseCase(repository: repository).execute(now: testBase)
        #expect(repository.ranOnMain.value == false)
    }

    @Test func vocabListReadsHistoryOffMainWhenCalledFromMain() async throws {
        let repository = ThreadRecordingHistoryRepository()
        _ = try await DefaultFetchVocabsUseCase(
            vocabBookRepository: DefaultVocabBookRepository(context: makeInMemoryContext()),
            remoteVocabBookRepository: ControlledRemoteVocabBookRepository(),
            learningHistoryRepository: repository
        ).executeActive()
        #expect(repository.ranOnMain.value == false)
    }

    @Test func startQuizReadsHistoryOffMainWhenCalledFromMain() async throws {
        let books = DefaultVocabBookRepository(context: makeInMemoryContext())
        let book = try books.createBook(title: "my", bookType: .myBook, level: nil)
        for word in makeQuizWords(DefaultStartQuizUseCase.maxQuizWordCount + 1) { _ = try books.addVocab(bookId: book.id, from: word) }
        try books.setActive(id: book.id, isActive: true)
        let repository = ThreadRecordingHistoryRepository()
        _ = try await DefaultStartQuizUseCase(
            vocabBookRepository: books, learningHistoryRepository: repository, analytics: NoopAnalyticsTracker()
        ).execute()
        #expect(repository.ranOnMain.value == false)
    }
}

private final class ThreadRecordingHistoryRepository: LearningHistoryRepository {
    let ranOnMain = LockIsolated<Bool?>(nil)

    /// 부른 쪽에서 그대로 실행돼야 유스케이스가 도는 스레드를 알 수 있다
    nonisolated(nonsending) func fetchStatsRecords() async throws -> StudyStatsRecords {
        ranOnMain.setValue(pthread_main_np() != 0)
        return StudyStatsRecords(histories: [], sessions: [])
    }

    func addHistory(_: QuizAnswer) throws {}
    nonisolated(nonsending) func fetchAllHistory() async throws -> [LearningHistory] {
        ranOnMain.setValue(pthread_main_np() != 0)
        return []
    }

    nonisolated(nonsending) func fetchAnswerCounts() async throws -> [UUID: LearningStats] {
        ranOnMain.setValue(pthread_main_np() != 0)
        return [:]
    }

    func fetchLatestHistory() throws -> LearningHistory? { nil }
    func fetchHistory(vocabId _: UUID) throws -> [LearningHistory] { [] }
    func accuracy(vocabId _: UUID) throws -> Double? { nil }
}
