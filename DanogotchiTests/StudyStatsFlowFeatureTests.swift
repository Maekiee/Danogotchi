import ComposableArchitecture
@testable import Danogotchi
import Foundation
import Testing

@MainActor
final class StudyStatsFlowFeatureTests {
    @Test func statsButtonPushesStatsOnlyOnce() async {
        let store = makeStore()
        await store.send(.calendar(.delegate(.navigate(.stats)))) {
            $0.path.append(.stats(StudyStatsFeature.State()))
        }
        await store.receive(\.calendar.disappeared)
        await store.send(.calendar(.delegate(.navigate(.stats))))
        await store.finish()
    }

    @Test func wordsMorePushesWordListOnlyOnce() async throws {
        let store = makeStore()
        let words = [word("journey"), word("moment")]
        let statsID = try await pushStats(store)
        _ = try await pushWords(words, from: statsID, store)

        await store.send(.path(.element(id: statsID, action: .stats(.delegate(.navigate(.words(words)))))))
        await store.finish()
    }

    @Test func calendarWordOpensDailyDetailAndWordListWordOpensTotalDetail() async throws {
        let store = makeStore()
        let journey = word("journey")

        await store.send(.calendar(.delegate(.navigate(.word(journey, isDaily: true))))) {
            $0.wordDetail = .init(word: journey, isDaily: true)
        }
        await store.send(.binding(.set(\.wordDetail, nil))) {
            $0.wordDetail = nil
        }

        let statsID = try await pushStats(store)
        let wordsID = try await pushWords([journey], from: statsID, store)
        await store.send(.path(.element(id: wordsID, action: .words(.delegate(.navigate(.word(journey, isDaily: false))))))) {
            $0.wordDetail = .init(word: journey, isDaily: false)
        }
        await store.finish()
    }

    @Test func navigationIsIgnoredWhileWordDetailIsPresented() async {
        let store = makeStore()
        let journey = word("journey")
        await store.send(.calendar(.delegate(.navigate(.word(journey, isDaily: true))))) {
            $0.wordDetail = .init(word: journey, isDaily: true)
        }

        await store.send(.calendar(.delegate(.navigate(.stats))))
        await store.send(.calendar(.delegate(.navigate(.word(word("moment"), isDaily: true)))))
        #expect(store.state.path.isEmpty)
        await store.finish()
    }

    @Test func closeFromEveryScreenIsHandedToPresenter() async throws {
        let store = makeStore()
        await store.send(.calendar(.delegate(.close)))
        await store.receive(\.delegate.close)

        let statsID = try await pushStats(store)
        await store.send(.path(.element(id: statsID, action: .stats(.delegate(.close)))))
        await store.receive(\.delegate.close)

        let wordsID = try await pushWords([word("journey")], from: statsID, store)
        await store.send(.path(.element(id: wordsID, action: .words(.delegate(.close)))))
        await store.receive(\.delegate.close)
        await store.finish()
    }

    private func pushStats(_ store: TestStoreOf<StudyStatsFlowFeature>) async throws -> StackElementID {
        await store.send(.calendar(.delegate(.navigate(.stats)))) {
            $0.path.append(.stats(StudyStatsFeature.State()))
        }
        await store.receive(\.calendar.disappeared)
        return try #require(store.state.path.ids.last)
    }

    private func pushWords(
        _ words: [VocabStats], from statsID: StackElementID, _ store: TestStoreOf<StudyStatsFlowFeature>
    ) async throws -> StackElementID {
        await store.send(.path(.element(id: statsID, action: .stats(.delegate(.navigate(.words(words))))))) {
            $0.path.append(.words(StudyStatsWordListFeature.State(words: words)))
        }
        return try #require(store.state.path.ids.last)
    }

    private func word(_ text: String) -> VocabStats {
        let id = UUID()
        let snapshot = LearningHistory(id: UUID(), vocabId: id, isCorrect: true, createAt: statsDate(), wordSnapshot: text)
        return VocabStats(id: id, snapshot: snapshot, total: 2, correct: 1)
    }

    private func makeStore() -> TestStoreOf<StudyStatsFlowFeature> {
        TestStore(initialState: StudyStatsFlowFeature.State()) {
            StudyStatsFlowFeature()
        }
    }
}
