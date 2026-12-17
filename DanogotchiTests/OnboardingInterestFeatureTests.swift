import ComposableArchitecture
import CoreData
@testable import Danogotchi
import Testing

@MainActor
final class OnboardingInterestFeatureTests {
    private let downloadFailure = AlertState<Never>.notice(
        TextState("단어장을 받지 못했어요. 네트워크 연결을 확인하고 다시 시도해주세요.")
    )

    @Test func interestCardsExcludeMyBookAndStartUnselected() {
        let state = OnboardingInterestFeature.State()
        #expect(state.topics == BookTopic.allCases.filter { $0 != .myBook })
        #expect(state.selectedTopic == nil)
        #expect(!state.isNextEnabled)
    }

    @Test func selectionMarksOneCardAndReselectingKeepsIt() async throws {
        let (store, _) = try makeStore()
        await store.send(.topicTapped(.travel)) {
            $0.selectedTopic = .travel
        }
        #expect(store.state.isNextEnabled)

        // 같은 주제를 다시 골라도 그대로다
        await store.send(.topicTapped(.travel))

        await store.send(.topicTapped(.life)) {
            $0.selectedTopic = .life
        }
    }

    @Test func nextWithoutSelectionDoesNothing() async throws {
        let (store, environment) = try makeStore()
        await store.send(.nextButtonTapped)
        #expect(!store.state.isLoading)
        #expect(environment.remote.fetchedKeys.isEmpty)
        #expect(try environment.books.readActiveBooks().isEmpty)
    }

    @Test func nextDownloadsSelectedTopicA1ThenFinishes() async throws {
        let (store, environment) = try makeStore()
        let serverWords = makeServerVocabs(lifeA1, words: ["breakfast", "laundry"])
        environment.remote.vocabs[lifeA1] = serverWords
        await store.send(.topicTapped(.life)) {
            $0.selectedTopic = .life
        }
        await tapNextAndFinish(store)

        #expect(environment.remote.fetchedKeys == [lifeA1])
        let active = try environment.books.readActiveBooks()
        #expect(active.map(\.key) == [lifeA1])
        #expect(active.first?.vocabList.map(\.id) == serverWords.map(\.id))
    }

    @Test func downloadFailureAlertsAndStaysThenRetrySucceeds() async throws {
        let (store, environment) = try makeStore()
        environment.remote.vocabs[travelA1] = makeServerVocabs(travelA1, words: ["airport"])
        environment.remote.vocabsError = URLError(.notConnectedToInternet)
        await store.send(.topicTapped(.travel)) {
            $0.selectedTopic = .travel
        }
        await tapNextAndFail(store)
        #expect(store.state.isNextEnabled)
        #expect(try environment.books.readActiveBooks().isEmpty)

        environment.remote.vocabsError = nil
        await store.send(.alert(.dismiss)) {
            $0.alert = nil
        }
        await tapNextAndFinish(store)
        #expect(try (environment.books.readActiveBooks().map(\.key)) == [travelA1])
    }

    @Test func selectionWhileDownloadingIsIgnored() async throws {
        // 받는 중인 상태
        let (store, environment) = try makeStore(
            state: OnboardingInterestFeature.State(selectedTopic: .life, isLoading: true)
        )
        await store.send(.topicTapped(.business))
        #expect(store.state.selectedTopic == .life)
        #expect(!store.state.isNextEnabled)
        // 받는 중에는 다시 받지 않는다
        await store.send(.nextButtonTapped)
        #expect(environment.remote.fetchedKeys.isEmpty)
    }

    @Test func choosingAnotherTopicAgainKeepsOnlyItActiveAndKeepsEarlierWords() async throws {
        let (store, environment) = try makeStore()
        environment.remote.vocabs[travelA1] = makeServerVocabs(travelA1, words: ["airport"])
        environment.remote.vocabs[lifeA1] = makeServerVocabs(lifeA1, words: ["breakfast"])
        await store.send(.topicTapped(.travel)) {
            $0.selectedTopic = .travel
        }
        await tapNextAndFinish(store)

        // 온보딩을 다시 해 다른 주제를 고른 상황
        await store.send(.topicTapped(.life)) {
            $0.selectedTopic = .life
        }
        await tapNextAndFinish(store)
        #expect(try (environment.books.readActiveBooks().map(\.key)) == [lifeA1])
        let travel = try #require(try environment.books.readBookSummary(key: travelA1))
        #expect(!travel.isActive)
        #expect(try (environment.books.fetchVocabs(inBookId: travel.id).map(\.word)) == ["airport"])
    }

    @Test func failedOnboardingActivationStaysAndNextTapRetries() async throws {
        let (store, environment) = try makeStore(seeds: false)
        // 이미 받은 기존 설치본 — 저장 실패만 본다
        _ = try environment.books.createBook(title: "travel", bookType: .travel, level: .a1)
        await store.send(.topicTapped(.travel)) {
            $0.selectedTopic = .travel
        }

        environment.context.failsSave = true
        await tapNextAndFail(store)

        environment.context.failsSave = false
        await store.send(.alert(.dismiss)) {
            $0.alert = nil
        }
        await tapNextAndFinish(store)
        #expect(try (environment.books.readActiveBooks().map(\.key)) == [travelA1])
        #expect(environment.remote.fetchedKeys.isEmpty)
    }

    private func tapNextAndFinish(_ store: TestStoreOf<OnboardingInterestFeature>) async {
        // 받는 동안 다음 버튼이 막힌다
        await store.send(.nextButtonTapped) {
            $0.isLoading = true
        }
        await store.receive(\.selectResponse) {
            $0.isLoading = false
        }
        await store.receive(\.delegate.finished)
    }

    private func tapNextAndFail(_ store: TestStoreOf<OnboardingInterestFeature>) async {
        await store.send(.nextButtonTapped) {
            $0.isLoading = true
        }
        await store.receive(\.selectResponse) {
            $0.isLoading = false
            $0.alert = self.downloadFailure
        }
    }

    /// 기본은 첫 설치 상태 — 나의 단어장만 있고 추천 단어장은 서버에서 받는다
    private func makeStore(
        state: OnboardingInterestFeature.State = OnboardingInterestFeature.State(), seeds: Bool = true
    ) throws -> (TestStoreOf<OnboardingInterestFeature>, OnboardingTestEnvironment) {
        let environment = OnboardingTestEnvironment()
        if seeds { try DatabaseSeeder.seedIfNeeded(context: environment.context) }
        let store = TestStore(initialState: state) {
            OnboardingInterestFeature()
        } withDependencies: {
            $0.onboardingClient = environment.client
        }
        return (store, environment)
    }
}
