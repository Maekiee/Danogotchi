import ComposableArchitecture
@testable import Domain
@testable import FeatureLibrary
@testable import FeatureMain
@testable import FeatureQuiz
@testable import FeatureSetup
@testable import FeatureStudyStats
import Foundation
import Testing

@MainActor
final class MainFeatureTests {
    private let refreshCount = LockIsolated(0)

    @Test func menuOpensItsFlow() async {
        let store = makeStore()
        await store.send(.explore(.delegate(.menuTapped(.library)))) {
            $0.destination = .library(LibraryFlowFeature.State())
        }
        await store.send(.explore(.delegate(.menuTapped(.setting))))
        await close(store, .library(.delegate(.close)))

        await store.send(.explore(.delegate(.menuTapped(.setting)))) {
            $0.destination = .setting(SettingFlowFeature.State())
        }
        await close(store, .setting(.delegate(.close)))

        await store.send(.explore(.delegate(.menuTapped(.calendar)))) {
            $0.destination = .calendar(StudyStatsFlowFeature.State())
        }
        await close(store, .calendar(.delegate(.close)))

        await store.send(.explore(.delegate(.menuTapped(.pet)))) {
            $0.destination = .pet(PetFeature.State())
        }
        await close(store, .pet(.delegate(.close)))

        #expect(refreshCount.value == 4, "띄운 흐름이 닫힐 때마다 단어를 다시 읽는다")
        await store.finish()
    }

    @Test func startedQuizOpensQuizAndFinishingReturnsWithRefresh() async {
        let store = makeStore()
        let words = makeQuizWords(4)
        let quizData = QuizData(words: words, allWord: words)
        await store.send(.explore(.delegate(.quizStarted(quizData)))) {
            $0.destination = .quiz(QuizFlowFeature.State(quizData: quizData))
        }

        await close(store, .quiz(.delegate(.finished)))
        #expect(refreshCount.value == 1)
        await store.finish()
    }

    /// 흐름이 닫기를 알리면 destination을 비우고 단어 둘러보기를 새로고침한다
    private func close(_ store: TestStoreOf<MainFeature>, _ action: MainFeature.Destination.Action) async {
        await store.send(.destination(.presented(action))) {
            $0.destination = nil
        }
        await store.receive(\.explore.refresh)
        await store.receive(\.explore.itemsResponse)
    }

    private func makeStore() -> TestStoreOf<MainFeature> {
        TestStore(initialState: MainFeature.State()) {
            MainFeature()
        } withDependencies: {
            fixQuizDependencies(&$0, uuid: .constant(UUID(0)))
            $0.withRandomNumberGenerator = WithRandomNumberGenerator(FixedRandomNumberGenerator())
            $0.exploreVocabClient.fetchActive = { [refreshCount] in
                refreshCount.withValue { $0 += 1 }
                return []
            }
        }
    }
}
