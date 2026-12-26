import ConcurrencyExtras
@testable import Domain
@testable import DomainTesting
import Foundation
import Testing

/// 전체 학습 이력을 훑는 계산이 메인에서 불려도 화면을 막지 않는지 본다
@MainActor
final class StatsUseCaseIsolationTests {
    private let ranOnMain = LockIsolated<Bool?>(nil)

    @Test func calendarRunsOffMainWhenCalledFromMain() async throws {
        let repository = MockLearningHistoryRepository(fetchAllHistoryHandler: { [ranOnMain] in
            ranOnMain.setValue(pthread_main_np() != 0)
            return []
        })
        _ = try await repository.fetchAllHistory()
        #expect(ranOnMain.value == true, "Mock은 부른 쪽에서 그대로 실행돼야 유스케이스가 도는 스레드를 알 수 있다")

        _ = try await DefaultFetchCalendarUseCase(repository: repository).execute(now: testBase, calendar: .current)
        #expect(ranOnMain.value == false)
    }

    @Test func studyStatsRunsOffMainWhenCalledFromMain() async throws {
        let repository = MockLearningHistoryRepository(fetchStatsRecordsHandler: { [ranOnMain] in
            ranOnMain.setValue(pthread_main_np() != 0)
            return StudyStatsRecords(histories: [], sessions: [])
        })
        _ = try await repository.fetchStatsRecords()
        #expect(ranOnMain.value == true, "Mock은 부른 쪽에서 그대로 실행돼야 유스케이스가 도는 스레드를 알 수 있다")

        _ = try await DefaultFetchStudyStatsUseCase(repository: repository).execute(now: testBase)
        #expect(ranOnMain.value == false)
    }
}
