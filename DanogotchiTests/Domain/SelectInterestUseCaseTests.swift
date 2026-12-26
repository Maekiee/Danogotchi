import ConcurrencyExtras
@testable import Domain
@testable import DomainTesting
import Foundation
import Testing

@MainActor
final class SelectInterestUseCaseTests {
    private let travel = VocabBookSummary(id: UUID(), key: travelA1, isActive: true)
    private let life = VocabBookSummary(id: UUID(), key: lifeA1, isActive: false)
    private let activeChanges = LockIsolated<[UUID: Bool]>([:])
    private let analytics = MockAnalyticsTracking(trackHandler: { _ in })

    @Test func downloadFailureKeepsPreviousActiveBooks() async {
        let useCase = makeUseCase(books: [travel], remote: MockRemoteVocabBookRepository(
            fetchVocabsHandler: { _ in throw URLError(.notConnectedToInternet) }
        ))

        await #expect(throws: URLError(.notConnectedToInternet)) { try await useCase.execute(topic: .life) }
        #expect(activeChanges.value.isEmpty)
        #expect(analytics.trackCalls.value.isEmpty)
    }

    @Test func successLeavesOnlySelectedBookActiveAndTracksInterestOnce() async throws {
        try await makeUseCase(books: [travel, life]).execute(topic: .life)

        #expect(activeChanges.value == [life.id: true, travel.id: false])
        #expect(analytics.trackCalls.value == [.interestSelected(topic: .life)])
    }

    /// 앱처럼 단어장 켜기는 따로 기록하지 않음
    private func makeUseCase(
        books: [VocabBookSummary], remote: MockRemoteVocabBookRepository = MockRemoteVocabBookRepository()
    ) -> DefaultSelectInterestUseCase {
        let repository = MockVocabBookRepository(
            setActiveHandler: { [activeChanges] id, isActive in activeChanges.withValue { $0[id] = isActive } },
            readBookSummariesHandler: { books }
        )
        return DefaultSelectInterestUseCase(
            setActiveBookUseCase: DefaultSetActiveBookUseCase(
                vocabBookRepository: repository, remoteVocabBookRepository: remote, analytics: NoopAnalyticsTracker()
            ),
            vocabBookRepository: repository,
            analytics: analytics
        )
    }
}
