import ComposableArchitecture
@testable import Domain
@testable import FeatureMain
@testable import FeatureSupport
import Foundation
import Testing

@MainActor
final class ExploreVocabFeatureTests {
    // MARK: - 발음

    @Test func speakButtonForwardsTextToSynthesizer() async {
        let spoken = LockIsolated<[String]>([])
        let store = makeStore {
            $0.speak = { text in spoken.withValue { $0.append(text) } }
        }
        await store.send(.speakButtonTapped("apple")).finish()
        await store.send(.speakButtonTapped("banana")).finish()
        #expect(spoken.value == ["apple", "banana"])
        await store.finish()
    }

    @Test func speakingTextStreamDrivesState() async {
        let (texts, continuation) = AsyncStream.makeStream(of: String?.self)
        let store = makeStore {
            $0.speakingTexts = { texts }
            $0.activeBookChanges = { .finished }
            $0.themeImageFileURLs = { .finished }
        }
        let task = await store.send(.task)

        continuation.yield("apple")
        await store.receive(\.speakingTextChanged) {
            $0.speakingText = "apple"
        }
        continuation.yield(nil)
        await store.receive(\.speakingTextChanged) {
            $0.speakingText = nil
        }
        await task.cancel()
        await store.finish()
    }

    // MARK: - 단어 로드·저장·학습 시작

    @Test func refreshLoadsLearningWordsAndEmptiesWithoutActiveBook() async {
        let words = makeLearningVocabs(3)
        let active = LockIsolated(words)
        let store = makeStore { $0.fetchActive = { active.value } }

        await store.send(.refresh)
        await store.receive(\.itemsResponse.success) {
            $0.items = self.shuffled(words)
        }

        active.setValue([])
        await store.send(.refresh)
        await store.receive(\.itemsResponse.success) {
            $0.items = []
        }
        await store.finish()
    }

    /// 먼저 보낸 요청이 늦게 끝나도 새로 읽은 단어를 덮지 않는다
    @Test func refreshCancelsPreviousRequestAndIgnoresItsLateResponse() async {
        let words = makeLearningVocabs(2)
        let oldWords = makeLearningVocabs(3)
        let attempts = LockIsolated(0)
        let store = makeStore {
            $0.fetchActive = {
                if attempts.withValue({ $0 += 1; return $0 }) == 1 {
                    try? await Task.never()
                    return oldWords
                }
                return words
            }
        }
        await store.send(.refresh)
        await store.send(.refresh)
        await store.receive(\.itemsResponse.success) {
            $0.items = self.shuffled(words)
        }
        await store.finish()
    }

    @Test func readFailureKeepsScreenAndAlerts() async {
        let words = makeLearningVocabs(2)
        let reportCount = LockIsolated(0)
        let store = makeStore(state: ExploreVocabFeature.State(items: words)) {
            $0.fetchActive = { throw CocoaError(.fileReadUnknown) }
            $0.reportError = { _ in reportCount.withValue { $0 += 1 } }
        }
        await store.send(.refresh)
        await store.receive(\.itemsResponse.failure) {
            $0.alert = .notice(TextState("단어를 불러오지 못했어요. 다시 시도해주세요."))
        }
        #expect(store.state.items == words)
        #expect(reportCount.value == 1, "읽기 실패는 한 번 보고한다")
        await store.finish()
    }

    @Test func saveToggleUpdatesOnlyThatWordAndKeepsOrder() async {
        let words = makeLearningVocabs(3)
        let toggled = LockIsolated<[UUID]>([])
        let store = makeStore(state: ExploreVocabFeature.State(items: words)) {
            $0.toggleSave = { vocab in
                toggled.withValue { $0.append(vocab.id) }
                return true
            }
        }
        await store.send(.saveButtonTapped(words[1]))
        await store.receive(\.saveResponse) {
            $0.items[1].isSaved = true
        }
        #expect(toggled.value == [words[1].word.id])
        await store.finish()
    }

    @Test func saveToggleFailureKeepsListAndAlerts() async {
        let words = makeLearningVocabs(3)
        let reportCount = LockIsolated(0)
        let store = makeStore(state: ExploreVocabFeature.State(items: words)) {
            $0.toggleSave = { _ in throw CocoaError(.fileWriteOutOfSpace) }
            $0.reportError = { _ in reportCount.withValue { $0 += 1 } }
        }
        await store.send(.saveButtonTapped(words[1]))
        await store.receive(\.saveResponse) {
            $0.alert = .notice(TextState("저장하지 못했어요. 다시 시도해주세요."))
        }
        #expect(reportCount.value == 1)
        await store.finish()
    }

    @Test func startLearningHandsQuizToMain() async {
        let words = makeQuizWords(4)
        let quizData = QuizData(words: words, allWord: words)
        let store = makeStore { $0.startQuiz = { .success(quizData) } }
        await store.send(.startLearningButtonTapped) {
            $0.startQuizStatus = .starting
        }
        await store.receive(\.startQuizResponse.success) {
            $0.startQuizStatus = .idle
        }
        await store.receive(\.delegate.quizStarted, quizData)
        await store.finish()
    }

    @Test func startLearningAlertsWhenQuizCannotStart() async {
        let outcomes: [(Result<StartQuizResult, Error>, TextState)] = [
            (.success(.noWords), TextState("학습할 단어가 없습니다.")),
            (.success(.notEnoughWords), TextState("최소 4개 이상의 단어가 필요합니다.")),
            (.failure(CocoaError(.fileReadUnknown)), TextState("학습을 시작하지 못했어요. 다시 시도해주세요."))
        ]
        let reportCount = LockIsolated(0)
        for (result, message) in outcomes {
            let store = makeStore {
                $0.startQuiz = { try result.get() }
                $0.reportError = { _ in reportCount.withValue { $0 += 1 } }
            }
            await store.send(.startLearningButtonTapped) {
                $0.startQuizStatus = .starting
            }
            await store.receive(\.startQuizResponse) {
                $0.startQuizStatus = .idle
                $0.alert = .notice(message)
            }
            await store.finish()
        }
        #expect(reportCount.value == 1, "단어 부족은 실패가 아니다 — 읽기 실패만 보고한다")
    }

    @Test func tapsWhileStartingQuizAreIgnored() async {
        let store = makeStore(state: ExploreVocabFeature.State(startQuizStatus: .starting))
        await store.send(.startLearningButtonTapped)
        await store.send(.menuButtonTapped(.library))
        await store.finish()
    }

    @Test func sameWordSetKeepsShuffledOrderAndChangedSetReshuffles() async {
        let words = makeLearningVocabs(6)
        let changed = words + makeLearningVocabs(1)
        let active = LockIsolated(Array(words.reversed()))
        let store = makeStore(state: ExploreVocabFeature.State(items: words)) { $0.fetchActive = { active.value } }

        await store.send(.refresh)
        await store.receive(\.itemsResponse.success)

        active.setValue(changed)
        await store.send(.refresh)
        await store.receive(\.itemsResponse.success) {
            $0.items = self.shuffled(changed)
        }
        await store.finish()
    }

    @Test func activeBookChangeReloads() async {
        let (changes, continuation) = AsyncStream.makeStream(of: Void.self)
        let words = makeLearningVocabs(2)
        let store = makeStore {
            $0.speakingTexts = { .finished }
            $0.activeBookChanges = { changes }
            $0.themeImageFileURLs = { .finished }
            $0.fetchActive = { words }
        }
        let task = await store.send(.task)
        continuation.yield()

        await store.receive(\.refresh)
        await store.receive(\.itemsResponse.success) {
            $0.items = self.shuffled(words)
        }
        await task.cancel()
        await store.finish()
    }

    @Test func themeStreamDrivesState() async {
        let (urls, continuation) = AsyncStream.makeStream(of: URL?.self)
        let url = URL(fileURLWithPath: "/tmp/theme.heic")
        let store = makeStore {
            $0.speakingTexts = { .finished }
            $0.activeBookChanges = { .finished }
            $0.themeImageFileURLs = { urls }
        }
        let task = await store.send(.task)
        continuation.yield(url)
        await store.receive(\.themeChanged) {
            $0.themeImageFileURL = url
        }
        await task.cancel()
        await store.finish()
    }

    @Test func menuButtonIsHandedToMain() async {
        let store = makeStore()
        await store.send(.menuButtonTapped(.pet))
        await store.receive(\.delegate.menuTapped, .pet)
        await store.finish()
    }

    private func makeLearningVocabs(_ count: Int) -> [LearningVocab] {
        makeQuizWords(count).map { LearningVocab(word: $0, stats: nil) }
    }

    /// 새 단어 구성을 받았을 때 화면이 보이는 순서
    private func shuffled(_ items: [LearningVocab]) -> [LearningVocab] {
        var generator = FixedRandomNumberGenerator()
        return items.shuffled(using: &generator)
    }

    private func makeStore(
        state: ExploreVocabFeature.State = ExploreVocabFeature.State(),
        _ update: (inout ExploreVocabClient) -> Void = { _ in }
    ) -> TestStoreOf<ExploreVocabFeature> {
        TestStore(initialState: state) {
            ExploreVocabFeature()
        } withDependencies: {
            $0.withRandomNumberGenerator = WithRandomNumberGenerator(FixedRandomNumberGenerator())
            update(&$0.exploreVocabClient)
        }
    }
}
