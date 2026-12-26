import ComposableArchitecture
@testable import Domain
@testable import DomainTesting
@testable import FeatureLibrary
@testable import FeatureSupport
import Foundation
import Testing

@MainActor
final class VocabBookDetailFeatureTests {
    private let words = makeServerVocabs(travelA1, words: ["airport", "depart"]).map { LearningVocab(word: $0, stats: nil) }
    private let activeChangeFailure = AlertState<Never>.notice(
        TextState("단어장 상태를 변경하거나 불러오지 못했어요. 다시 시도해주세요.")
    )

    // MARK: - 조회

    @Test func appearLoadsWordsAndActiveState() async {
        let store = makeStore {
            $0.fetchWords = { [words] _, _ in words }
            $0.isActive = { _ in true }
        }
        await appear(store)

        #expect(store.state.words == words)
        #expect(store.state.isActive)
        #expect(store.state.isDownloaded)
        #expect(store.state.loadStatus == .idle)
        #expect(store.state.alert == nil)
        await store.finish()
    }

    @Test func spinnerShowsOnlyBeforeFirstWords() {
        #expect(VocabBookDetailFeature.State(key: travelA1, loadStatus: .loading).showsSpinner)
        #expect(!VocabBookDetailFeature.State(key: travelA1, words: words, loadStatus: .loading).showsSpinner)
        #expect(!VocabBookDetailFeature.State(key: travelA1).showsSpinner)
    }

    @Test func readFailureAlertsAndIsReportedOnce() async {
        let reportCount = LockIsolated(0)
        let store = makeStore {
            $0.fetchWords = { _, _ in throw URLError(.notConnectedToInternet) }
            $0.isActive = { _ in nil }
            $0.reportError = { _ in reportCount.withValue { $0 += 1 } }
        }
        await appear(store)

        #expect(store.state.words.isEmpty)
        #expect(store.state.alert == .notice(TextState("단어를 불러오지 못했어요. 다시 시도해주세요.")))
        #expect(reportCount.value == 1, "오프라인 거르기는 CrashReportPolicy 몫")
        await store.finish()
    }

    // MARK: - 학습중 변경

    @Test(arguments: [true, false])
    func startLearningButtonTogglesActive(isActive: Bool) async {
        let changes = LockIsolated<[Bool]>([])
        let store = makeStore(state: VocabBookDetailFeature.State(
            key: travelA1, words: words, isActive: !isActive, isDownloaded: true
        )) {
            $0.setActive = { _, isActive, _ in changes.withValue { $0.append(isActive) } }
        }
        await store.send(.startLearningButtonTapped) {
            $0.activeChangeStatus = .changing
        }
        await receiveActive(isActive, in: store)
        #expect(changes.value == [isActive])
        await store.finish()
    }

    @Test func startLearningFailureAlertsAndKeepsInactive() async {
        let reportCount = LockIsolated(0)
        let store = makeStore(state: VocabBookDetailFeature.State(key: travelA1, words: words, isDownloaded: true)) {
            $0.setActive = { _, _, _ in throw CocoaError(.fileWriteOutOfSpace) }
            $0.reportError = { _ in reportCount.withValue { $0 += 1 } }
        }
        await store.send(.startLearningButtonTapped) {
            $0.activeChangeStatus = .changing
        }
        await store.receive(\.setActiveResponse.failure) {
            $0.activeChangeStatus = .idle
            $0.alert = self.activeChangeFailure
        }
        #expect(!store.state.isActive)
        #expect(reportCount.value == 1)
        await store.finish()
    }

    /// 받지 않은 단어장도 서버를 한 번만 읽도록 읽어 둔 단어를 넘긴다
    @Test func loadedWordsAreReusedOnReappearAndStartLearning() async {
        let loaded = LockIsolated<[[Vocab]]>([])
        let store = makeStore(state: VocabBookDetailFeature.State(key: businessA1)) {
            $0.fetchWords = { [words] _, vocabs in
                loaded.withValue { $0.append(vocabs) }
                return words
            }
            $0.isActive = { _ in nil }
            $0.setActive = { _, _, vocabs in loaded.withValue { $0.append(vocabs) } }
        }
        await appear(store)
        #expect(!store.state.isDownloaded)
        await appear(store)

        await store.send(.startLearningButtonTapped) {
            $0.activeChangeStatus = .changing
        }
        await receiveActive(true, in: store)
        let vocabs = words.map(\.word)
        #expect(loaded.value == [[], vocabs, vocabs])
        await store.finish()
    }

    @Test func startLearningTappedBeforeWordsArriveWaitsForThem() async {
        let loaded = LockIsolated<[[Vocab]]>([])
        let store = makeStore(state: VocabBookDetailFeature.State(key: businessA1, loadStatus: .loading)) {
            $0.setActive = { _, _, vocabs in loaded.withValue { $0.append(vocabs) } }
        }
        await store.send(.startLearningButtonTapped) {
            $0.activeChangeStatus = .waitingForWords(true)
        }
        await store.send(.startLearningButtonTapped)
        #expect(loaded.value.isEmpty)

        await store.send(.wordsResponse(.success(words))) {
            $0.loadStatus = .idle
            $0.words = self.words
            $0.activeChangeStatus = .changing
        }
        await receiveActive(true, in: store)
        #expect(loaded.value == [words.map(\.word)])
        await store.finish()
    }

    /// 단어 읽기가 끝나지 않아도 저장해야 바로 뒤로 가도 잃지 않는다
    @Test(arguments: [true, false])
    func startLearningOnDownloadedBookDoesNotWaitForWords(tapsFirst: Bool) async {
        let changes = LockIsolated<[Bool]>([])
        let store = makeStore(state: VocabBookDetailFeature.State(key: travelA1, loadStatus: .loading)) {
            $0.setActive = { _, isActive, _ in changes.withValue { $0.append(isActive) } }
        }
        if tapsFirst {
            await store.send(.startLearningButtonTapped) {
                $0.activeChangeStatus = .waitingForWords(true)
            }
        }
        await store.send(.activeResponse(.success(false))) {
            $0.isDownloaded = true
            if tapsFirst { $0.activeChangeStatus = .changing }
        }
        if !tapsFirst {
            await store.send(.startLearningButtonTapped) {
                $0.activeChangeStatus = .changing
            }
        }
        await receiveActive(true, in: store)
        #expect(store.state.loadStatus == .loading)
        #expect(changes.value == [true])
        await store.finish()
    }

    // MARK: - 저장·메뉴

    @Test func saveToggleUpdatesOnlyThatWord() async {
        let isSaved = LockIsolated(false)
        let store = makeStore(state: VocabBookDetailFeature.State(key: travelA1, words: words)) {
            $0.toggleSave = { _ in isSaved.withValue { $0.toggle(); return $0 } }
        }
        await store.send(.saveButtonTapped(words[0].word))
        await store.receive(\.saveResponse) {
            $0.words[0].isSaved = true
        }
        await store.send(.saveButtonTapped(words[0].word))
        await store.receive(\.saveResponse) {
            $0.words[0].isSaved = false
        }
        await store.finish()
    }

    @Test func saveFailureAlertsAndLeavesListUnchanged() async {
        let reportCount = LockIsolated(0)
        let store = makeStore(state: VocabBookDetailFeature.State(key: travelA1, words: words)) {
            $0.toggleSave = { _ in throw CocoaError(.fileWriteOutOfSpace) }
            $0.reportError = { _ in reportCount.withValue { $0 += 1 } }
        }
        await store.send(.saveButtonTapped(words[0].word))
        await store.receive(\.saveResponse) {
            $0.alert = .notice(TextState("저장하지 못했어요. 다시 시도해주세요."))
        }
        #expect(reportCount.value == 1)
        await store.finish()
    }

    @Test func moreMenuDoesNotOpenWithOldWordWhileReloading() async {
        let store = makeStore(state: VocabBookDetailFeature.State(key: travelA1, words: words, loadStatus: .loading))
        await store.send(.moreButtonTapped(words[0].word))
        await store.finish()
    }

    @Test func failedDeletionKeepsVisibleWordAndRetryRemovesIt() async {
        let word = Vocab.mock()
        let fails = LockIsolated(true)
        let reportCount = LockIsolated(0)
        let store = makeStore(state: VocabBookDetailFeature.State(
            key: VocabBookKey(topic: .myBook, level: nil), words: [LearningVocab(word: word, stats: nil)]
        )) {
            $0.delete = { _ in if fails.value { throw CocoaError(.fileWriteOutOfSpace) } }
            $0.reportError = { _ in reportCount.withValue { $0 += 1 } }
        }

        await store.send(.moreButtonTapped(word)) {
            $0.menu = .wordMenu(for: word)
            $0.menuVocabID = word.id
        }
        await store.send(.menu(.presented(.deleteButtonTapped(word)))) {
            $0.menu = nil
        }
        await store.receive(\.deleteResponse) {
            $0.alert = .notice(TextState("삭제하지 못했어요. 다시 시도해주세요."))
        }
        #expect(store.state.words.map(\.word) == [word])
        #expect(reportCount.value == 1)

        fails.setValue(false)
        await store.send(.alert(.dismiss)) {
            $0.alert = nil
        }
        await store.send(.moreButtonTapped(word)) {
            $0.menu = .wordMenu(for: word)
        }
        await store.send(.menu(.presented(.deleteButtonTapped(word)))) {
            $0.menu = nil
        }
        await store.receive(\.deleteResponse) {
            $0.words = []
        }
        await store.finish()
    }

    @Test func menuOffersEditOnlyForWordsWrittenByUser() async {
        let store = makeStore(state: VocabBookDetailFeature.State(key: VocabBookKey(topic: .myBook, level: nil)))
        let own = Vocab.mock()
        let saved = words[0].word.copiedToMyBook(id: UUID(), createAt: testBase)

        await store.send(.moreButtonTapped(own)) {
            $0.menuVocabID = own.id
            $0.menu = ConfirmationDialogState(titleVisibility: .visible) {
                TextState(verbatim: "apple")
            } actions: {
                ButtonState(action: .editButtonTapped(own)) { TextState("수정하기") }
                ButtonState(role: .destructive, action: .deleteButtonTapped(own)) { TextState("지우기") }
                ButtonState(role: .cancel) { TextState("취소") }
            }
        }
        await store.send(.menu(.presented(.editButtonTapped(own)))) {
            $0.menu = nil
        }
        await store.receive(\.delegate.editTapped, own)

        await store.send(.moreButtonTapped(saved)) {
            $0.menuVocabID = saved.id
            $0.menu = ConfirmationDialogState(titleVisibility: .visible) {
                TextState(verbatim: "airport")
            } actions: {
                ButtonState(role: .destructive, action: .deleteButtonTapped(saved)) { TextState("지우기") }
                ButtonState(role: .cancel) { TextState("취소") }
            }
        }
        await store.finish()
    }

    /// 단어 읽기와 학습중 읽기는 끝나는 순서가 정해져 있지 않으므로 이 구간만 끈다
    private func appear(_ store: TestStoreOf<VocabBookDetailFeature>) async {
        await store.withExhaustivity(.off) {
            await store.send(.appeared) {
                $0.loadStatus = .loading
            }.finish()
            await store.skipReceivedActions(strict: false)
        }
    }

    private func receiveActive(_ isActive: Bool, in store: TestStoreOf<VocabBookDetailFeature>) async {
        await store.receive(\.setActiveResponse.success) {
            $0.activeChangeStatus = .idle
            $0.isActive = isActive
        }
    }

    private func makeStore(
        state: VocabBookDetailFeature.State = VocabBookDetailFeature.State(key: travelA1),
        _ update: (inout VocabBookDetailClient) -> Void = { _ in }
    ) -> TestStoreOf<VocabBookDetailFeature> {
        TestStore(initialState: state) {
            VocabBookDetailFeature()
        } withDependencies: {
            update(&$0.vocabBookDetailClient)
        }
    }
}
