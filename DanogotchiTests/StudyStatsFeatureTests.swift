import ComposableArchitecture
@testable import Danogotchi
import Foundation
import Testing

@MainActor
final class StudyStatsFeatureTests {
    private let firstID = UUID(0)
    private let secondID = UUID(1)

    @Test func closeButtonTappedSendsCloseAndCancelsLoading() async {
        let errorCount = LockIsolated(0)
        let stats = makeStats()
        let store = makeStore(fetch: { _ in
            try await Task.sleep(for: .seconds(3600))
            return stats
        }, reportError: { _ in errorCount.withValue { $0 += 1 } })
        await store.send(.appeared) { $0.loadStatus = .loading(self.firstID) }
        await store.send(.closeButtonTapped) { $0.loadStatus = .idle }
        await store.receive(.delegate(.close))
        await store.finish()
        #expect(errorCount.value == 0)
    }

    @Test func appearedLoadsOnlyWhenStatsIsNil() async {
        let fetchCount = LockIsolated(0)
        let stats = makeStats()
        let store = makeStore(fetch: { _ in
            fetchCount.withValue { $0 += 1 }
            return stats
        })
        await store.send(.appeared) { $0.loadStatus = .loading(self.firstID) }
        await store.receive(.loaded(firstID, stats)) {
            $0.loadStatus = .idle
            $0.stats = stats
        }
        // 단어 목록에서 돌아와도 다시 읽지 않음
        await store.send(.appeared)
        #expect(fetchCount.value == 1)
    }

    @Test func donutSelectionsIgnoreTouchEnd() async {
        let stats = makeStats()
        var state = StudyStatsFeature.State()
        state.stats = stats
        let store = makeStore(state: state, fetch: { _ in stats })
        await store.send(.topicSelected("travel")) { $0.selectedTopic = "travel" }
        await store.send(.topicSelected(nil))
        await store.send(.partSelected("noun")) { $0.selectedPart = "noun" }
        await store.send(.partSelected(nil))
    }

    @Test func refreshCancelsPreviousRequestAndIgnoresItsLateResponse() async {
        let attempts = LockIsolated(0)
        let errorCount = LockIsolated(0)
        let stats = makeStats()
        let store = makeStore(fetch: { _ in
            if attempts.withValue({ $0 += 1; return $0 }) == 1 {
                do { try await Task.sleep(for: .seconds(3600)) } catch { throw CocoaError(.fileReadUnknown) }
            }
            return stats
        }, reportError: { _ in errorCount.withValue { $0 += 1 } })
        await store.send(.appeared) { $0.loadStatus = .loading(self.firstID) }
        await store.send(.refresh) { $0.loadStatus = .loading(self.secondID) }
        await store.receive(.loaded(secondID, stats)) {
            $0.loadStatus = .idle
            $0.stats = stats
        }
        await store.send(.loaded(firstID, stats))
        await store.finish()
        #expect(errorCount.value == 0)
    }

    @Test func failedLoadRetriesAndCanLoadEmptyStats() async {
        let attempts = LockIsolated(0)
        let errors = LockIsolated<[NSError]>([])
        let stats = makeStats()
        let store = makeStore(fetch: { _ in
            let attempt = attempts.withValue { $0 += 1; return $0 }
            if attempt == 1 { throw CocoaError(.fileReadUnknown) }
            return stats
        }, reportError: { error in errors.withValue { $0.append(error as NSError) } })
        await store.send(.appeared) { $0.loadStatus = .loading(self.firstID) }
        await store.receive(.loadFailed(firstID)) { $0.loadStatus = .failed }
        await store.send(.disappeared)
        #expect(errors.value.map(\.domain) == [NSCocoaErrorDomain])
        #expect(errors.value.map(\.code) == [CocoaError.Code.fileReadUnknown.rawValue])
        await store.send(.refresh) { $0.loadStatus = .loading(self.secondID) }
        await store.receive(.loaded(secondID, stats)) {
            $0.loadStatus = .idle
            $0.stats = stats
        }
        #expect(store.state.stats?.totalAnswers == 0)
        #expect(errors.value.count == 1)
    }

    @Test func wordsTappedSendsAllWords() async {
        let words = makeQuizWords(2)
        let rows = [makeQuizAnswer(words[0], createAt: statsDate()).history,
                    makeQuizAnswer(words[1], isCorrect: false, createAt: statsDate()).history]
        let stats = StudyStats(records: .init(histories: rows, sessions: []), now: statsDate())
        var state = StudyStatsFeature.State()
        state.stats = stats
        let store = makeStore(state: state, fetch: { _ in stats })
        await store.send(.wordsTapped)
        await store.receive(.delegate(.navigate(.words(stats.words))))
        #expect(stats.words.count == 2)
    }

    @Test func reloadResetsDonutSelections() async {
        let stats = makeStats()
        var state = StudyStatsFeature.State()
        state.stats = stats
        state.selectedTopic = "travel"
        state.selectedPart = "noun"
        let store = makeStore(state: state, fetch: { _ in stats })
        // 로딩 중엔 선택 유지, 새 통계 도착 시 초기화
        await store.send(.refresh) { $0.loadStatus = .loading(self.firstID) }
        await store.receive(.loaded(firstID, stats)) {
            $0.loadStatus = .idle
            $0.selectedTopic = nil
            $0.selectedPart = nil
        }
    }

    private func makeStats() -> StudyStats {
        StudyStats(records: .init(histories: [], sessions: []), now: statsDate())
    }

    private func makeStore(
        state: StudyStatsFeature.State = StudyStatsFeature.State(),
        fetch: @escaping @Sendable (Date) async throws -> StudyStats,
        reportError: @escaping @Sendable (Error) -> Void = { _ in }
    ) -> TestStoreOf<StudyStatsFeature> {
        TestStore(initialState: state) {
            StudyStatsFeature()
        } withDependencies: {
            $0.studyStatsClient = StudyStatsClient(fetch: fetch, reportError: reportError)
            $0.date = .constant(statsDate())
            $0.uuid = .incrementing
        }
    }
}
