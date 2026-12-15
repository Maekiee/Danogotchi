import ComposableArchitecture
@testable import Danogotchi
import Foundation
import Testing

@MainActor
final class MainFeatureTests {
    private let refreshCount = LockIsolated(0)

    @Test func menuOpensItsFlow() async {
        let store = makeStore()
        await store.send(.explore(.delegate(.menuTapped(.library))))
        #expect(store.state.destination == .library(LibraryFlowFeature.State()))
        // 이미 띄운 것이 있으면 다시 띄우지 않는다
        await store.send(.explore(.delegate(.menuTapped(.setting))))
        #expect(store.state.destination == .library(LibraryFlowFeature.State()))
        await close(store, .library(.delegate(.close)))

        await store.send(.explore(.delegate(.menuTapped(.setting))))
        #expect(store.state.destination == .setting(SettingFlowFeature.State()))
        await close(store, .setting(.delegate(.close)))

        await store.send(.explore(.delegate(.menuTapped(.calendar))))
        #expect(store.state.destination == .calendar(StudyStatsFlowFeature.State()))
        await close(store, .calendar(.delegate(.close)))

        await store.send(.explore(.delegate(.menuTapped(.pet))))
        #expect(store.state.destination == .pet(PetFeature.State()))
        await close(store, .pet(.delegate(.close)))

        #expect(refreshCount.value == 4, "띄운 흐름이 닫힐 때마다 단어를 다시 읽는다")
    }

    @Test func startedQuizOpensQuizAndFinishingReturnsWithRefresh() async {
        let store = makeStore()
        let words = makeQuizWords(4)
        await store.send(.explore(.delegate(.quizStarted(QuizData(words: words, allWord: words)))))
        guard case .quiz = store.state.destination else {
            Issue.record("퀴즈가 열리지 않음")
            return
        }

        await close(store, .quiz(.delegate(.finished)))
        #expect(refreshCount.value == 1)
    }

    /// 흐름이 닫기를 알리면 destination을 비우고 단어 둘러보기를 새로고침한다
    private func close(_ store: TestStoreOf<MainFeature>, _ action: MainFeature.Destination.Action) async {
        await store.send(.destination(.presented(action)))
        #expect(store.state.destination == nil)
        await store.receive(\.explore.refresh)
        await store.receive(\.explore.itemsResponse)
    }

    private func makeStore() -> TestStoreOf<MainFeature> {
        let store = TestStore(initialState: MainFeature.State()) {
            MainFeature()
        } withDependencies: {
            fixQuizDependencies(&$0)
            $0.exploreVocabClient.fetchActive = { [refreshCount] in
                refreshCount.withValue { $0 += 1 }
                return []
            }
        }
        store.exhaustivity = .off
        return store
    }
}
