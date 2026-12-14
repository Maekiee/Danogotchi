import ComposableArchitecture
@testable import Danogotchi
import Foundation
import Testing

@MainActor
final class StudyStatsFeatureTests {
    private let firstID = UUID(0)
    private let secondID = UUID(1)

    @Test func closeButtonTappedCallsOnCloseAndCancelsLoading() async {
        let closedCount = LockIsolated(0)
        let errorCount = LockIsolated(0)
        let stats = makeStats()
        let store = TestStore(initialState: StudyStatsFeature.State()) {
            StudyStatsFeature(fetch: { _ in
                try await Task.sleep(for: .seconds(3600))
                return stats
            }, reportError: { _ in errorCount.withValue { $0 += 1 } },
            onClose: { closedCount.withValue { $0 += 1 } })
        } withDependencies: { $0.uuid = .incrementing }
        await store.send(.appeared) { $0.loadStatus = .loading(self.firstID) }
        await store.send(.closeButtonTapped) { $0.loadStatus = .idle }
        await store.finish()
        #expect(closedCount.value == 1)
        #expect(errorCount.value == 0)
    }

    @Test func appearedLoadsOnlyWhenStatsIsNil() async {
        let fetchCount = LockIsolated(0)
        let stats = makeStats()
        let store = TestStore(initialState: StudyStatsFeature.State()) {
            StudyStatsFeature(fetch: { _ in
                fetchCount.withValue { $0 += 1 }
                return stats
            }, reportError: { _ in }, onClose: {})
        } withDependencies: { $0.uuid = .incrementing }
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
        let store = TestStore(initialState: state) {
            StudyStatsFeature(fetch: { _ in stats }, reportError: { _ in }, onClose: {})
        }
        await store.send(.topicSelected("travel")) { $0.selectedTopic = "travel" }
        await store.send(.topicSelected(nil))
        await store.send(.partSelected("noun")) { $0.selectedPart = "noun" }
        await store.send(.partSelected(nil))
    }

    @Test func refreshCancelsPreviousRequestAndIgnoresItsLateResponse() async {
        let attempts = LockIsolated(0)
        let errorCount = LockIsolated(0)
        let stats = makeStats()
        let store = TestStore(initialState: StudyStatsFeature.State()) {
            StudyStatsFeature(fetch: { _ in
                if attempts.withValue({ $0 += 1; return $0 }) == 1 {
                    do { try await Task.sleep(for: .seconds(3600)) } catch { throw CocoaError(.fileReadUnknown) }
                }
                return stats
            }, reportError: { _ in errorCount.withValue { $0 += 1 } }, onClose: {})
        } withDependencies: { $0.uuid = .incrementing }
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
        let store = TestStore(initialState: StudyStatsFeature.State()) {
            StudyStatsFeature(fetch: { _ in
                let attempt = attempts.withValue { $0 += 1; return $0 }
                if attempt == 1 { throw CocoaError(.fileReadUnknown) }
                return stats
            }, reportError: { error in errors.withValue { $0.append(error as NSError) } }, onClose: {})
        } withDependencies: { $0.uuid = .incrementing }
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
        let destinations = LockIsolated<[StudyStatsDestination]>([])
        var state = StudyStatsFeature.State()
        state.stats = stats
        let store = TestStore(initialState: state) {
            StudyStatsFeature(fetch: { _ in stats }, reportError: { _ in }, onClose: {},
                              onNavigate: { route in destinations.withValue { $0.append(route) } })
        }
        await store.send(.wordsTapped)
        await store.finish()
        #expect(stats.words.count == 2)
        #expect(destinations.value == [.words(stats.words)])
    }

    @Test func reloadResetsDonutSelections() async {
        let stats = makeStats()
        var state = StudyStatsFeature.State()
        state.stats = stats
        state.selectedTopic = "travel"
        state.selectedPart = "noun"
        let store = TestStore(initialState: state) {
            StudyStatsFeature(fetch: { _ in stats }, reportError: { _ in }, onClose: {})
        } withDependencies: { $0.uuid = .incrementing }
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
}
