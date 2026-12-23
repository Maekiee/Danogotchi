import ComposableArchitecture
@testable import Danogotchi
import Foundation
import Testing

@MainActor
final class StudyStatsWordListFeatureTests {
    private let words = [
        stats("journey", correct: 3, total: 4, part: .noun),
        stats("prepare", correct: 1, total: 4, part: .verb),
        stats("moment", correct: 2, total: 4, part: .noun)
    ]

    @Test func listStartsFromLowAccuracyAndFollowsOrderAndPart() async {
        let store = makeStore()
        #expect(shownWords(store) == ["prepare", "moment", "journey"])

        await store.send(.binding(.set(\.order, .highAccuracy))) { $0.order = .highAccuracy }
        #expect(shownWords(store) == ["journey", "moment", "prepare"])

        await store.send(.binding(.set(\.part, .noun))) { $0.part = .noun }
        #expect(shownWords(store) == ["journey", "moment"])

        await store.send(.binding(.set(\.part, nil))) { $0.part = nil }
        #expect(shownWords(store) == ["journey", "moment", "prepare"])
        await store.finish()
    }

    @Test func wordTappedOpensTotalDetail() async {
        let store = makeStore()
        await store.send(.wordTapped(words[1]))
        await store.receive(\.delegate.navigate, .word(words[1], isDaily: false))
        await store.finish()
    }

    @Test func closeButtonSendsClose() async {
        let store = makeStore()
        await store.send(.closeButtonTapped)
        await store.receive(\.delegate.close)
        await store.finish()
    }

    private func shownWords(_ store: TestStoreOf<StudyStatsWordListFeature>) -> [String?] {
        store.state.sortedWords.map(\.snapshot.wordSnapshot)
    }

    private func makeStore() -> TestStoreOf<StudyStatsWordListFeature> {
        TestStore(initialState: StudyStatsWordListFeature.State(words: words)) {
            StudyStatsWordListFeature()
        }
    }
}

private func stats(_ word: String, correct: Int, total: Int, part: PartOfSpeech) -> VocabStats {
    let id = UUID()
    let snapshot = LearningHistory(
        id: UUID(), vocabId: id, isCorrect: true, createAt: statsDate(),
        wordSnapshot: word, partOfSpeechSnapshot: part.rawValue
    )
    return VocabStats(id: id, snapshot: snapshot, total: total, correct: correct)
}
