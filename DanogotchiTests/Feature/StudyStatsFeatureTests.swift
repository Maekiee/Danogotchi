import ComposableArchitecture
@testable import Domain
@testable import FeatureStudyStats
import Foundation
import Testing

@MainActor
final class StudyStatsFeatureTests {
    private let emptyStats = StudyStats(records: .init(histories: [], sessions: []), now: statsDate())

    @Test func closeButtonTappedSendsCloseAndCancelsLoading() async {
        let store = makeStore { $0.fetch = { try await Task.never() } }
        await store.send(.appeared) { $0.loadStatus = .loading }
        await store.send(.closeButtonTapped) { $0.loadStatus = .idle }
        await store.receive(\.delegate.close)
        await store.finish()
    }

    @Test func appearedLoadsOnlyWhenStatsIsNil() async {
        let fetchCount = LockIsolated(0)
        let (responses, continuation) = AsyncStream.makeStream(of: StudyStats.self)
        let store = makeStore {
            $0.fetch = {
                fetchCount.withValue { $0 += 1 }
                for await stats in responses { return stats }
                throw CancellationError()
            }
        }
        await store.send(.appeared) { $0.loadStatus = .loading }
        await store.send(.appeared)
        continuation.yield(emptyStats)
        await store.receive(\.statsResponse.success) {
            $0.loadStatus = .idle
            $0.stats = self.emptyStats
        }
        await store.send(.appeared)
        #expect(fetchCount.value == 1)
        await store.finish()
    }

    @Test func donutSelectionsAreKeptIndependently() async {
        let store = makeStore(state: StudyStatsFeature.State(stats: emptyStats))
        await store.send(.topicSelected("travel")) { $0.selectedTopic = "travel" }
        await store.send(.partSelected("noun")) { $0.selectedPart = "noun" }
        await store.finish()
    }

    /// 취소된 요청이 뒤늦게 실패해도 화면에 반영하지 않고 보고하지도 않는다
    @Test func refreshCancelsPreviousRequestAndIgnoresItsLateResponse() async {
        let attempts = LockIsolated(0)
        let store = makeStore {
            $0.fetch = { [emptyStats] in
                if attempts.withValue({ $0 += 1; return $0 }) == 1 {
                    do { try await Task.never() } catch { throw CocoaError(.fileReadUnknown) }
                }
                return emptyStats
            }
        }
        await store.send(.appeared) { $0.loadStatus = .loading }
        await store.send(.refresh)
        await store.receive(\.statsResponse.success) {
            $0.loadStatus = .idle
            $0.stats = self.emptyStats
        }
        await store.finish()
    }

    @Test func failedLoadRetriesAndCanLoadEmptyStats() async {
        let attempts = LockIsolated(0)
        let errors = LockIsolated<[NSError]>([])
        let store = makeStore {
            $0.fetch = { [emptyStats] in
                if attempts.withValue({ $0 += 1; return $0 }) == 1 { throw CocoaError(.fileReadUnknown) }
                return emptyStats
            }
            $0.reportError = { error in errors.withValue { $0.append(error as NSError) } }
        }
        await store.send(.appeared) { $0.loadStatus = .loading }
        await store.receive(\.statsResponse.failure) { $0.loadStatus = .failed }
        #expect(errors.value.map(\.domain) == [NSCocoaErrorDomain])
        #expect(errors.value.map(\.code) == [CocoaError.Code.fileReadUnknown.rawValue])
        await store.send(.refresh) { $0.loadStatus = .loading }
        await store.receive(\.statsResponse.success) {
            $0.loadStatus = .idle
            $0.stats = self.emptyStats
        }
        #expect(store.state.stats?.totalAnswers == 0)
        #expect(errors.value.count == 1)
        await store.finish()
    }

    @Test func wordsButtonTappedSendsAllWords() async {
        let words = makeQuizWords(2)
        let rows = [makeQuizAnswer(words[0], createAt: statsDate()).history,
                    makeQuizAnswer(words[1], isCorrect: false, createAt: statsDate()).history]
        let stats = StudyStats(records: .init(histories: rows, sessions: []), now: statsDate())
        let store = makeStore(state: StudyStatsFeature.State(stats: stats))
        await store.send(.wordsButtonTapped)
        await store.receive(\.delegate.navigate, .words(stats.words))
        #expect(stats.words.count == 2)
        await store.finish()
    }

    @Test func reloadResetsDonutSelections() async {
        let store = makeStore(
            state: StudyStatsFeature.State(stats: emptyStats, selectedTopic: "travel", selectedPart: "noun")
        ) {
            $0.fetch = { [emptyStats] in emptyStats }
        }
        await store.send(.refresh) { $0.loadStatus = .loading }
        await store.receive(\.statsResponse.success) {
            $0.loadStatus = .idle
            $0.selectedTopic = nil
            $0.selectedPart = nil
        }
        await store.finish()
    }

    private func makeStore(
        state: StudyStatsFeature.State = StudyStatsFeature.State(), _ update: (inout StudyStatsClient) -> Void = { _ in }
    ) -> TestStoreOf<StudyStatsFeature> {
        TestStore(initialState: state) {
            StudyStatsFeature()
        } withDependencies: {
            update(&$0.studyStatsClient)
        }
    }
}
