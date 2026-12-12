@testable import Danogotchi
import Foundation
import RxCocoa
import RxSwift
import Testing

@MainActor
final class ExploreVocabViewModelTests {
    @Test func speakTappedForwardsTextToSynthesizer() {
        let screen = Screen()

        screen.speakTapped.accept("apple")
        screen.speakTapped.accept("banana")

        #expect(screen.synthesizer.spoken == ["apple", "banana"])
    }

    @Test func speakingTextStreamDrivesOutput() async {
        let screen = Screen()
        // 스트림은 최신 값 하나만 버퍼링하므로 단계마다 전달을 기다린다
        await waitForSpeakingText(screen, toBe: [nil], "구독 즉시 현재 값")

        screen.speakTapped.accept("apple")
        await waitForSpeakingText(screen, toBe: [nil, "apple"], "발음 시작")

        screen.synthesizer.stop()
        await waitForSpeakingText(screen, toBe: [nil, "apple", nil], "발음 종료")
    }

    private func waitForSpeakingText(_ screen: Screen, toBe expected: [String?], _ step: String) async {
        let delivered = TestExpectation(description: step)
        screen.onSpeakingText = { if $0 == expected { delivered.fulfill() } }
        await fulfillment(of: [delivered], timeout: 2)
        screen.onSpeakingText = nil
    }

    @MainActor
    private final class Screen {
        let synthesizer = RecordingSpeechSynthesizer()
        let speakTapped = PublishRelay<String>()
        var onSpeakingText: (([String?]) -> Void)?
        private var received: [String?] = []
        private let disposeBag = DisposeBag()
        /// ViewModel이 해제되면 disposeBag이 구독을 끊으므로 픽스처가 붙잡는다
        private let viewModel: ExploreVocabViewModel

        init() {
            viewModel = ExploreVocabViewModel(
                fetchVocabsUseCase: StubFetchVocabsUseCase(),
                startQuizUseCase: StubStartQuizUseCase(),
                toggleSaveVocabUseCase: StubToggleSaveVocabUseCase(),
                observeThemeUseCase: StubObserveThemeUseCase(),
                speechSynthesizer: synthesizer,
                reportError: { _ in }
            )
            let output = viewModel.transform(input: ExploreVocabViewModel.Input(
                viewWillAppear: .never(),
                startLearningTapped: .never(),
                saveVocabTrigger: .never(),
                speakTapped: speakTapped.asObservable()
            ))
            output.speakingText
                .drive(with: self) { owner, text in
                    owner.received.append(text)
                    owner.onSpeakingText?(owner.received)
                }
                .disposed(by: disposeBag)
        }
    }
}

private final class RecordingSpeechSynthesizer: SpeechSynthesizing {
    private(set) var spoken: [String] = []
    private var current: String?
    private let broadcaster = AsyncBroadcaster<String?>()

    var speakingText: AsyncStream<String?> {
        broadcaster.stream(current: { self.current })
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

private struct StubFetchVocabsUseCase: FetchVocabsUseCase {
    var activeBookChanged: AsyncStream<Void> { AsyncStream { $0.finish() } }
    func execute(key _: VocabBookKey, loaded _: [Vocab]) async throws -> [VocabDisplayInfo] { [] }
    func executeActive() throws -> [VocabDisplayInfo] { [] }
}

private struct StubStartQuizUseCase: StartQuizUseCase {
    func execute() throws -> StartQuizResult { .noWords }
}

private struct StubToggleSaveVocabUseCase: ToggleSaveVocabUseCase {
    func execute(vocab _: Vocab) throws -> Bool { false }
}

private struct StubObserveThemeUseCase: ObserveThemeUseCase {
    func execute() -> AsyncStream<URL?> { AsyncStream { $0.finish() } }
}

// MARK: - 단어 로드·저장·학습 시작

@MainActor
extension ExploreVocabViewModelTests {
    @Test func appearLoadsLearningWords() {
        let screen = FullScreen()
        let words = makeDisplayInfos(3)
        screen.fetch.content = .success(words)

        screen.appear.accept(())

        #expect(Set(screen.items) == Set(words))
        #expect(screen.alerts.isEmpty)
    }

    @Test func noLearningBookEmptiesScreenWithoutAlert() {
        let screen = FullScreen()
        screen.fetch.content = .success(makeDisplayInfos(2))
        screen.appear.accept(())

        // 학습중을 모두 끄면 카드가 빈다
        screen.fetch.content = .success([])
        screen.appear.accept(())
        #expect(screen.items.isEmpty)
        #expect(screen.alerts.isEmpty)
    }

    @Test func readFailureKeepsScreenAndAlerts() {
        let screen = FullScreen()
        let words = makeDisplayInfos(2)
        screen.fetch.content = .success(words)
        screen.appear.accept(())

        screen.fetch.content = .failure(CocoaError(.fileReadUnknown))
        screen.appear.accept(())
        #expect(Set(screen.items) == Set(words))
        #expect(screen.alerts == [String(localized: "단어를 불러오지 못했어요. 다시 시도해주세요.")])
        #expect(screen.reporter.errors.count == 1, "읽기 실패는 한 번 보고한다")
    }

    @Test func saveToggleUpdatesOnlyThatWordAndKeepsOrder() {
        let screen = FullScreen()
        screen.fetch.content = .success(makeDisplayInfos(3))
        screen.appear.accept(())
        let order = screen.items.map(\.word.id)
        let target = screen.items[1]

        screen.toggle.result = .success(true)
        screen.save.accept(target)
        #expect(screen.items.map(\.isSaved) == [false, true, false])
        #expect(screen.items.map(\.word.id) == order)
        #expect(screen.toggle.toggled == [target.word.id])
    }

    @Test func saveToggleFailureKeepsListAndAlerts() {
        let screen = FullScreen()
        screen.fetch.content = .success(makeDisplayInfos(3))
        screen.appear.accept(())

        screen.toggle.result = .failure(CocoaError(.fileWriteOutOfSpace))
        screen.save.accept(screen.items[1])
        #expect(screen.items.map(\.isSaved) == [false, false, false])
        #expect(screen.alerts == [String(localized: "저장하지 못했어요. 다시 시도해주세요.")])
        #expect(screen.reporter.errors.isEmpty, "저장 실패는 saveOrRollback이 기록한다")
    }

    @Test func startLearningMapsEveryOutcome() {
        let screen = FullScreen()
        let words = makeQuizWords(4)
        screen.start.result = .success(.success(QuizData(words: words, allWord: words)))
        screen.startLearning.accept(())
        #expect(screen.quizzes.map { $0.words.map(\.id) } == [words.map(\.id)])

        screen.start.result = .success(.noWords)
        screen.startLearning.accept(())
        screen.start.result = .success(.notEnoughWords)
        screen.startLearning.accept(())
        screen.start.result = .failure(CocoaError(.fileReadUnknown))
        screen.startLearning.accept(())

        #expect(screen.quizzes.count == 1)
        #expect(screen.alerts == [
            String(localized: "학습할 단어가 없습니다."),
            String(localized: "최소 4개 이상의 단어가 필요합니다."),
            String(localized: "학습을 시작하지 못했어요. 다시 시도해주세요.")
        ])
        #expect(screen.reporter.errors.count == 1, "단어 부족은 실패가 아니다 — 읽기 실패만 보고한다")
    }

    @Test func sameWordSetKeepsShuffledOrderAndChangedSetReshuffles() {
        let screen = FullScreen()
        let words = makeDisplayInfos(6)
        screen.fetch.content = .success(words)
        screen.appear.accept(())
        let firstOrder = screen.items.map(\.word.id)
        #expect(Set(firstOrder) == Set(words.map(\.word.id)))

        // 같은 구성이면 입력 순서가 달라도 기존 순서를 유지한다
        screen.fetch.content = .success(words.reversed())
        screen.appear.accept(())
        #expect(screen.items.map(\.word.id) == firstOrder)

        let changed = words + makeDisplayInfos(1)
        screen.fetch.content = .success(changed)
        screen.appear.accept(())
        #expect(Set(screen.items.map(\.word.id)) == Set(changed.map(\.word.id)))
        #expect(screen.items.count == 7)
    }

    @Test func activeBookChangeReloadsOnMain() async {
        let screen = FullScreen()
        screen.fetch.content = .success(makeDisplayInfos(2))
        let reloaded = TestExpectation(description: "active book change reloads words")
        screen.onItems = { items in
            guard !items.isEmpty else { return }
            #expect(Thread.isMainThread)
            reloaded.fulfill()
        }

        screen.fetch.notifyActiveBookChanged()

        await fulfillment(of: [reloaded], timeout: 2)
        #expect(screen.fetch.executions == 1)
    }

    private func makeDisplayInfos(_ count: Int) -> [VocabDisplayInfo] {
        makeQuizWords(count).map { VocabDisplayInfo(word: $0, learningCount: 0, accuracy: 0) }
    }
}

@MainActor
private final class FullScreen {
    let fetch = ControlledFetchVocabsUseCase()
    let start = ControlledStartQuizUseCase()
    let toggle = ControlledToggleSaveVocabUseCase()
    let reporter = ErrorRecorder()
    let appear = PublishRelay<Void>()
    let startLearning = PublishRelay<Void>()
    let save = PublishRelay<VocabDisplayInfo>()
    private(set) var items: [VocabDisplayInfo] = []
    private(set) var quizzes: [QuizData] = []
    private(set) var alerts: [String] = []
    var onItems: (([VocabDisplayInfo]) -> Void)?
    private let viewModel: ExploreVocabViewModel
    private let disposeBag = DisposeBag()

    init() {
        viewModel = ExploreVocabViewModel(
            fetchVocabsUseCase: fetch,
            startQuizUseCase: start,
            toggleSaveVocabUseCase: toggle,
            observeThemeUseCase: StubObserveThemeUseCase(),
            speechSynthesizer: RecordingSpeechSynthesizer(),
            reportError: { [reporter] in reporter.record($0) }
        )
        let output = viewModel.transform(input: ExploreVocabViewModel.Input(
            viewWillAppear: appear.asObservable(),
            startLearningTapped: startLearning.asObservable(),
            saveVocabTrigger: save.asObservable(),
            speakTapped: .never()
        ))
        output.wordItems.drive(onNext: { [weak self] items in
            self?.items = items
            self?.onItems?(items)
        }).disposed(by: disposeBag)
        output.startQuiz.emit(onNext: { [weak self] in self?.quizzes.append($0) }).disposed(by: disposeBag)
        output.alertMessage.emit(onNext: { [weak self] in self?.alerts.append($0) }).disposed(by: disposeBag)
    }
}

private final class ErrorRecorder {
    private(set) var errors: [Error] = []
    func record(_ error: Error) { errors.append(error) }
}

private final class ControlledFetchVocabsUseCase: FetchVocabsUseCase {
    var content: Result<[VocabDisplayInfo], Error> = .success([])
    private(set) var executions = 0
    private var continuation: AsyncStream<Void>.Continuation?

    var activeBookChanged: AsyncStream<Void> {
        AsyncStream { [weak self] continuation in self?.continuation = continuation }
    }

    func execute(key _: VocabBookKey, loaded _: [Vocab]) async throws -> [VocabDisplayInfo] { try content.get() }

    func executeActive() throws -> [VocabDisplayInfo] {
        executions += 1
        return try content.get()
    }

    func notifyActiveBookChanged() { continuation?.yield(()) }
}

private final class ControlledStartQuizUseCase: StartQuizUseCase {
    var result: Result<StartQuizResult, Error> = .success(.noWords)
    func execute() throws -> StartQuizResult { try result.get() }
}

private final class ControlledToggleSaveVocabUseCase: ToggleSaveVocabUseCase {
    var result: Result<Bool, Error> = .success(true)
    private(set) var toggled: [UUID] = []
    func execute(vocab: Vocab) throws -> Bool {
        toggled.append(vocab.id)
        return try result.get()
    }
}
