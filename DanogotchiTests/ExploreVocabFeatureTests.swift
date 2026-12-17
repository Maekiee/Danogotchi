import ComposableArchitecture
@testable import Danogotchi
import Foundation
import Testing

@MainActor
final class ExploreVocabFeatureTests {
    private let environment = ExploreVocabTestEnvironment()

    // MARK: - 발음

    @Test func speakButtonForwardsTextToSynthesizer() async {
        let store = environment.makeStore()
        await store.send(.speakButtonTapped("apple"))
        await store.send(.speakButtonTapped("banana"))
        await store.finish()
        #expect(environment.synthesizer.spoken == ["apple", "banana"])
    }

    @Test func speakingTextStreamDrivesState() async {
        let store = environment.makeStore()
        let task = await store.send(.task)
        // 구독하면 지금 상태(발음 중 아님)를 먼저 받는다
        await store.receive(\.speakingTextChanged)

        await store.send(.speakButtonTapped("apple"))
        await store.receive(\.speakingTextChanged) {
            $0.speakingText = "apple"
        }

        environment.synthesizer.stop()
        await store.receive(\.speakingTextChanged) {
            $0.speakingText = nil
        }
        await task.cancel()
    }

    // MARK: - 단어 로드·저장·학습 시작

    @Test func refreshLoadsLearningWords() async {
        let store = environment.makeStore()
        let words = makeDisplayInfos(3)
        environment.fetch.content = .success(words)

        await store.send(.refresh)
        await store.receive(\.itemsResponse) {
            $0.items = shuffled(words)
        }

        #expect(Set(store.state.items) == Set(words))
        #expect(store.state.alert == nil)
    }

    @Test func noLearningBookEmptiesScreenWithoutAlert() async {
        let store = environment.makeStore()
        let words = makeDisplayInfos(2)
        environment.fetch.content = .success(words)
        await store.send(.refresh)
        await store.receive(\.itemsResponse) {
            $0.items = shuffled(words)
        }

        // 학습중을 모두 끄면 카드가 빈다
        environment.fetch.content = .success([])
        await store.send(.refresh)
        await store.receive(\.itemsResponse) {
            $0.items = []
        }
        #expect(store.state.alert == nil)
    }

    @Test func readFailureKeepsScreenAndAlerts() async {
        let store = environment.makeStore()
        let words = makeDisplayInfos(2)
        environment.fetch.content = .success(words)
        await store.send(.refresh)
        await store.receive(\.itemsResponse) {
            $0.items = shuffled(words)
        }

        environment.fetch.content = .failure(CocoaError(.fileReadUnknown))
        await store.send(.refresh)
        await store.receive(\.itemsResponse) {
            $0.alert = .notice(TextState("단어를 불러오지 못했어요. 다시 시도해주세요."))
        }
        #expect(Set(store.state.items) == Set(words))
        #expect(environment.reportCount.value == 1, "읽기 실패는 한 번 보고한다")
    }

    @Test func saveToggleUpdatesOnlyThatWordAndKeepsOrder() async {
        let store = environment.makeStore()
        let words = makeDisplayInfos(3)
        environment.fetch.content = .success(words)
        await store.send(.refresh)
        await store.receive(\.itemsResponse) {
            $0.items = shuffled(words)
        }
        let target = store.state.items[1]

        environment.toggle.result = .success(true)
        await store.send(.saveButtonTapped(target))
        await store.receive(\.saveResponse) {
            $0.items[1].isSaved = true
        }
        #expect(store.state.items.map(\.isSaved) == [false, true, false])
        #expect(environment.toggle.toggled == [target.word.id])
    }

    @Test func saveToggleFailureKeepsListAndAlerts() async {
        let store = environment.makeStore()
        let words = makeDisplayInfos(3)
        environment.fetch.content = .success(words)
        await store.send(.refresh)
        await store.receive(\.itemsResponse) {
            $0.items = shuffled(words)
        }

        environment.toggle.result = .failure(CocoaError(.fileWriteOutOfSpace))
        await store.send(.saveButtonTapped(store.state.items[1]))
        await store.receive(\.saveResponse) {
            $0.alert = .notice(TextState("저장하지 못했어요. 다시 시도해주세요."))
        }
        #expect(store.state.items.map(\.isSaved) == [false, false, false])
        #expect(environment.reportCount.value == 0, "저장 실패는 saveOrRollback이 기록한다")
    }

    @Test func startLearningMapsEveryOutcome() async {
        let store = environment.makeStore()
        let words = makeQuizWords(4)
        environment.start.result = .success(.success(QuizData(words: words, allWord: words)))
        await store.send(.startLearningButtonTapped) {
            $0.isStartingQuiz = true
        }
        await store.receive(\.startQuizResponse) {
            $0.isStartingQuiz = false
        }
        await store.receive(\.delegate.quizStarted)
        #expect(store.state.alert == nil)

        let failures: [(Result<StartQuizResult, Error>, TextState)] = [
            (.success(.noWords), TextState("학습할 단어가 없습니다.")),
            (.success(.notEnoughWords), TextState("최소 4개 이상의 단어가 필요합니다.")),
            (.failure(CocoaError(.fileReadUnknown)), TextState("학습을 시작하지 못했어요. 다시 시도해주세요."))
        ]
        for (result, message) in failures {
            environment.start.result = result
            await store.send(.startLearningButtonTapped) {
                $0.isStartingQuiz = true
            }
            await store.receive(\.startQuizResponse) {
                $0.isStartingQuiz = false
                $0.alert = .notice(message)
            }
        }
        #expect(environment.reportCount.value == 1, "단어 부족은 실패가 아니다 — 읽기 실패만 보고한다")
    }

    @Test func tapsWhileStartingQuizAreIgnored() async {
        let store = environment.makeStore()
        let words = makeQuizWords(4)
        environment.start.result = .success(.success(QuizData(words: words, allWord: words)))
        let (held, release) = AsyncStream<Void>.makeStream()
        environment.start.held = held
        await store.send(.startLearningButtonTapped) {
            $0.isStartingQuiz = true
        }
        await store.send(.startLearningButtonTapped)
        await store.send(.menuButtonTapped(.library))
        release.finish()
        await store.receive(\.startQuizResponse) {
            $0.isStartingQuiz = false
        }
        await store.receive(\.delegate.quizStarted)
        await store.finish()
        #expect(environment.start.executions == 1)

        // 시작이 끝나면 다시 받는다
        await store.send(.menuButtonTapped(.library))
        await store.receive(\.delegate.menuTapped)
    }

    @Test func sameWordSetKeepsShuffledOrderAndChangedSetReshuffles() async {
        let store = environment.makeStore()
        let words = makeDisplayInfos(6)
        environment.fetch.content = .success(words)
        await store.send(.refresh)
        await store.receive(\.itemsResponse) {
            $0.items = shuffled(words)
        }
        let firstOrder = store.state.items.map(\.word.id)
        #expect(Set(firstOrder) == Set(words.map(\.word.id)))

        // 같은 구성이면 입력 순서가 달라도 기존 순서를 유지한다
        environment.fetch.content = .success(words.reversed())
        await store.send(.refresh)
        await store.receive(\.itemsResponse)
        #expect(store.state.items.map(\.word.id) == firstOrder)

        let changed = words + makeDisplayInfos(1)
        environment.fetch.content = .success(changed)
        await store.send(.refresh)
        await store.receive(\.itemsResponse) {
            $0.items = shuffled(changed)
        }
        #expect(Set(store.state.items.map(\.word.id)) == Set(changed.map(\.word.id)))
        #expect(store.state.items.count == 7)
    }

    @Test func activeBookChangeReloads() async {
        let store = environment.makeStore()
        let words = makeDisplayInfos(2)
        environment.fetch.content = .success(words)
        let task = await store.send(.task)
        // 발음 상태 구독이 지금 상태(발음 중 아님)를 바로 보낸다
        await store.receive(\.speakingTextChanged)
        await waitUntil { self.environment.fetch.isObserved }

        environment.fetch.notifyActiveBookChanged()

        await store.receive(\.refresh)
        await store.receive(\.itemsResponse) {
            $0.items = shuffled(words)
        }
        #expect(environment.fetch.executions == 1)
        await task.cancel()
    }

    @Test func themeStreamDrivesState() async {
        let store = environment.makeStore()
        // 배경 테마와 발음 상태 구독이 함께 시작돼 첫 값이 오는 순서가 정해져 있지 않다
        store.exhaustivity = .off
        let url = URL(fileURLWithPath: "/tmp/theme.heic")
        environment.themeURLs = [url]
        let task = await store.send(.task)
        await store.waitUntil { $0.themeImageFileURL == url }
        await task.cancel()
    }

    @Test func menuButtonIsHandedToMain() async {
        let store = environment.makeStore()
        await store.send(.menuButtonTapped(.pet))
        await store.receive(\.delegate.menuTapped)
    }

    private func makeDisplayInfos(_ count: Int) -> [VocabDisplayInfo] {
        makeQuizWords(count).map { VocabDisplayInfo(word: $0, learningCount: 0, accuracy: 0) }
    }
}

/// 새 단어 구성을 받았을 때 화면이 보이는 순서
private func shuffled(_ items: [VocabDisplayInfo]) -> [VocabDisplayInfo] {
    var generator = FixedRandomNumberGenerator()
    return items.shuffled(using: &generator)
}

/// 값을 바꿔 가며 쓰는 유스케이스로 만든 단어 둘러보기 클라이언트
@MainActor
private final class ExploreVocabTestEnvironment {
    let fetch = ControlledFetchVocabsUseCase()
    let start = ControlledStartQuizUseCase()
    let toggle = ControlledToggleSaveVocabUseCase()
    let synthesizer = RecordingSpeechSynthesizer()
    let reportCount = LockIsolated(0)
    /// 구독하면 차례로 내보낼 배경 이미지 URL
    var themeURLs: [URL?] = []

    func makeStore() -> TestStoreOf<ExploreVocabFeature> {
        let client = ExploreVocabClient.live(
            fetchVocabsUseCase: fetch,
            startQuizUseCase: start,
            toggleSaveVocabUseCase: toggle,
            observeThemeUseCase: StubObserveThemeUseCase { [weak self] in self?.themeURLs ?? [] },
            speechSynthesizer: synthesizer,
            reportError: { [reportCount] _ in reportCount.withValue { $0 += 1 } }
        )
        return TestStore(initialState: ExploreVocabFeature.State()) {
            ExploreVocabFeature()
        } withDependencies: {
            $0.exploreVocabClient = client
            $0.withRandomNumberGenerator = WithRandomNumberGenerator(FixedRandomNumberGenerator())
        }
    }
}

private final class RecordingSpeechSynthesizer: SpeechSynthesizing {
    private(set) var spoken: [String] = []
    private var current: String?
    private let broadcaster = AsyncBroadcaster<String?>()

    var speakingText: AsyncStream<String?> {
        broadcaster.stream(current: { [current] in current })
    }

    func speak(_ text: String) {
        spoken.append(text)
        update(text)
    }

    func stop() {
        update(nil)
    }

    private func update(_ text: String?) {
        current = text
        broadcaster.send(text)
    }
}

private struct StubObserveThemeUseCase: ObserveThemeUseCase {
    let urls: () -> [URL?]

    func execute() -> AsyncStream<URL?> {
        AsyncStream { continuation in
            urls().forEach { continuation.yield($0) }
            continuation.finish()
        }
    }
}

private final class ControlledFetchVocabsUseCase: FetchVocabsUseCase {
    var content: Result<[VocabDisplayInfo], Error> = .success([])
    private(set) var executions = 0
    private var continuation: AsyncStream<Void>.Continuation?
    var isObserved: Bool { continuation != nil }

    var activeBookChanged: AsyncStream<Void> {
        AsyncStream { [weak self] continuation in self?.continuation = continuation }
    }

    func execute(key _: VocabBookKey, loaded _: [Vocab]) async throws -> [VocabDisplayInfo] { try content.get() }

    func executeActive() async throws -> [VocabDisplayInfo] {
        executions += 1
        return try content.get()
    }

    func notifyActiveBookChanged() { continuation?.yield(()) }
}

private final class ControlledStartQuizUseCase: StartQuizUseCase {
    var result: Result<StartQuizResult, Error> = .success(.noWords)
    private(set) var executions = 0
    /// 넣어 두면 끝날 때까지 응답을 미룬다
    var held: AsyncStream<Void>?

    func execute() async throws -> StartQuizResult {
        executions += 1
        if let held { for await _ in held {} }
        return try result.get()
    }
}

private final class ControlledToggleSaveVocabUseCase: ToggleSaveVocabUseCase {
    var result: Result<Bool, Error> = .success(true)
    private(set) var toggled: [UUID] = []
    func execute(vocab: Vocab) throws -> Bool {
        toggled.append(vocab.id)
        return try result.get()
    }
}
