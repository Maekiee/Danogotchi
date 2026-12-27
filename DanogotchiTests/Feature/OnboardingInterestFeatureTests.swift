import ComposableArchitecture
@testable import Domain
@testable import FeatureSetup
@testable import FeatureSupport
import Foundation
import Testing

@MainActor
final class OnboardingInterestFeatureTests {
    @Test func interestCardsExcludeMyBookAndStartUnselected() {
        let state = OnboardingInterestFeature.State()
        #expect(state.topics == BookTopic.allCases.filter { $0 != .myBook })
        #expect(state.selectedTopic == nil)
        #expect(!state.isNextEnabled)
    }

    @Test func selectionMarksOneCardAndReselectingKeepsIt() async {
        let store = makeStore()
        await store.send(.topicTapped(.travel)) {
            $0.selectedTopic = .travel
        }
        #expect(store.state.isNextEnabled)

        await store.send(.topicTapped(.travel))

        await store.send(.topicTapped(.life)) {
            $0.selectedTopic = .life
        }
        await store.finish()
    }

    @Test func nextWithoutSelectionDoesNothing() async {
        let store = makeStore()
        await store.send(.nextButtonTapped)
        await store.finish()
    }

    @Test func nextSavesSelectedTopicThenFinishes() async {
        let selected = LockIsolated<[BookTopic]>([])
        let store = makeStore(state: OnboardingInterestFeature.State(selectedTopic: .life)) {
            $0.selectInterest = { topic in selected.withValue { $0.append(topic) } }
        }
        await tapNextAndFinish(store)
        #expect(selected.value == [.life])
        await store.finish()
    }

    @Test func downloadFailureAlertsAndStaysThenRetrySucceeds() async {
        let fails = LockIsolated(true)
        let reportCount = LockIsolated(0)
        let store = makeStore(state: OnboardingInterestFeature.State(selectedTopic: .travel)) {
            $0.selectInterest = { _ in if fails.value { throw URLError(.notConnectedToInternet) } }
            $0.reportError = { _ in reportCount.withValue { $0 += 1 } }
        }

        await store.send(.nextButtonTapped) {
            $0.selectStatus = .selecting
        }
        await store.receive(\.selectResponse) {
            $0.selectStatus = .idle
            $0.alert = .notice(TextState("단어장을 받지 못했어요. 네트워크 연결을 확인하고 다시 시도해주세요."))
        }
        #expect(store.state.isNextEnabled)
        #expect(reportCount.value == 1)

        fails.setValue(false)
        await store.send(.alert(.dismiss)) {
            $0.alert = nil
        }
        await tapNextAndFinish(store)
        await store.finish()
    }

    @Test func tapsWhileDownloadingAreIgnored() async {
        let store = makeStore(state: OnboardingInterestFeature.State(selectedTopic: .life, selectStatus: .selecting))
        #expect(!store.state.isNextEnabled)
        await store.send(.topicTapped(.business))
        await store.send(.nextButtonTapped)
        await store.finish()
    }

    private func tapNextAndFinish(_ store: TestStoreOf<OnboardingInterestFeature>) async {
        await store.send(.nextButtonTapped) {
            $0.selectStatus = .selecting
        }
        await store.receive(\.selectResponse) {
            $0.selectStatus = .idle
        }
        await store.receive(\.delegate.finished)
    }

    private func makeStore(
        state: OnboardingInterestFeature.State = OnboardingInterestFeature.State(),
        _ update: (inout OnboardingClient) -> Void = { _ in }
    ) -> TestStoreOf<OnboardingInterestFeature> {
        TestStore(initialState: state) {
            OnboardingInterestFeature()
        } withDependencies: {
            update(&$0.onboardingClient)
        }
    }
}
