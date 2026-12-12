@testable import Danogotchi
import Foundation
import Testing

@MainActor
final class SelectInterestUseCaseTests {
    @Test func downloadFailureKeepsPreviousActiveBooks() async throws {
        let books = DefaultVocabBookRepository(context: makeInMemoryContext())
        let remote = ControlledRemoteVocabBookRepository()
        _ = try books.importBook(key: travelA1, vocabs: makeServerVocabs(travelA1, words: ["airport"]), isActive: true)
        remote.vocabsError = URLError(.notConnectedToInternet)
        let analytics = SpyAnalyticsTracker()
        let useCase = DefaultSelectInterestUseCase(
            setActiveBookUseCase: DefaultSetActiveBookUseCase(
                vocabBookRepository: books,
                remoteVocabBookRepository: remote,
                analytics: NoopAnalyticsTracker()
            ),
            vocabBookRepository: books,
            analytics: analytics
        )

        do {
            try await useCase.execute(topic: .life)
            Issue.record("받기 실패를 전달해야 한다")
        } catch {
            #expect((error as? URLError)?.code == .notConnectedToInternet)
        }
        #expect(try (books.readBookSummaries().map(\.key)) == [travelA1])
        #expect(try (books.readActiveBooks().map(\.key)) == [travelA1])
        #expect(analytics.events.isEmpty)
    }

    @Test func successTracksInterestSelectedOnce() async throws {
        let books = DefaultVocabBookRepository(context: makeInMemoryContext())
        _ = try books.importBook(key: travelA1, vocabs: makeServerVocabs(travelA1, words: ["airport"]), isActive: false)
        let analytics = SpyAnalyticsTracker()
        let useCase = DefaultSelectInterestUseCase(
            setActiveBookUseCase: DefaultSetActiveBookUseCase(
                vocabBookRepository: books,
                remoteVocabBookRepository: ControlledRemoteVocabBookRepository(),
                analytics: NoopAnalyticsTracker()
            ),
            vocabBookRepository: books,
            analytics: analytics
        )

        try await useCase.execute(topic: .travel)

        #expect(analytics.events == [.interestSelected(topic: .travel)])
    }
}
