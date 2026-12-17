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
        // 가려진 캘린더는 읽던 것을 멈춘다
        await store.receive(\.calendar.disappeared)
        // 연달아 눌러도 한 번만 연다
        await store.send(.calendar(.delegate(.navigate(.stats))))
    }

    @Test func wordsMorePushesWordListOnlyOnce() async throws {
        let store = makeStore()
        let words = [word("journey"), word("moment")]
        let statsID = try await pushStats(store)

        await store.send(.path(.element(id: statsID, action: .stats(.delegate(.navigate(.words(words))))))) {
            $0.path.append(.words(words))
        }
        await store.send(.path(.element(id: statsID, action: .stats(.delegate(.navigate(.words(words)))))))
    }

    @Test func calendarWordOpensDailyDetailAndWordListWordOpensTotalDetail() async {
        let store = makeStore()
        let journey = word("journey")

        await store.send(.calendar(.delegate(.navigate(.word(journey, isDaily: true))))) {
            $0.wordDetail = .init(word: journey, isDaily: true)
        }

        await store.send(.binding(.set(\.wordDetail, nil))) {
            $0.wordDetail = nil
        }
        await store.send(.wordTapped(journey)) {
            $0.wordDetail = .init(word: journey, isDaily: false)
        }
    }

    @Test func navigationIsIgnoredWhileWordDetailIsPresented() async {
        let store = makeStore()
        let journey = word("journey")
        await store.send(.calendar(.delegate(.navigate(.word(journey, isDaily: true))))) {
            $0.wordDetail = .init(word: journey, isDaily: true)
        }

        await store.send(.calendar(.delegate(.navigate(.stats))))
        await store.send(.wordTapped(word("moment")))
        #expect(store.state.path.isEmpty)
    }

    @Test func closeFromEveryScreenIsHandedToPresenter() async throws {
        let store = makeStore()
        await store.send(.calendar(.delegate(.close)))
        await store.receive(\.delegate.close)

        let statsID = try await pushStats(store)
        await store.send(.path(.element(id: statsID, action: .stats(.delegate(.close)))))
        await store.receive(\.delegate.close)

        await store.send(.closeButtonTapped)
        await store.receive(\.delegate.close)
    }

    private func pushStats(_ store: TestStoreOf<StudyStatsFlowFeature>) async throws -> StackElementID {
        await store.send(.calendar(.delegate(.navigate(.stats)))) {
            $0.path.append(.stats(StudyStatsFeature.State()))
        }
        await store.receive(\.calendar.disappeared)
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
