import ComposableArchitecture
@testable import Domain
@testable import FeatureLibrary
@testable import FeatureSupport
import Foundation
import Testing

@MainActor
final class AddVocabFeatureTests {
    private let saveFailure = AlertState<Never>.notice(TextState("저장하지 못했어요. 다시 시도해주세요."))

    @Test func saveIsEnabledOnlyWhenTrimmedWordAndMeaningAreNonEmpty() async {
        let store = makeStore()
        #expect(!store.state.canSave)
        await store.send(.binding(.set(\.word, "  apple "))) {
            $0.word = "  apple "
        }
        #expect(!store.state.canSave)
        await store.send(.binding(.set(\.meaning, "   "))) {
            $0.meaning = "   "
        }
        #expect(!store.state.canSave)
        await store.send(.binding(.set(\.meaning, " 사과 "))) {
            $0.meaning = " 사과 "
        }
        #expect(store.state.canSave)
        await store.send(.binding(.set(\.word, "\n"))) {
            $0.word = "\n"
        }
        #expect(!store.state.canSave)
        await store.finish()
    }

    @Test func addModeHasNoInitialForm() {
        let state = AddVocabFeature.State()
        #expect(!state.isEditing)
        #expect(state.title == "Add a word")
        #expect(state.saveButtonTitle == String(localized: "저장"))
        #expect(state.word.isEmpty)
        #expect(state.meaning.isEmpty)
        #expect(state.partOfSpeech == PartOfSpeech.allCases[0])
    }

    @Test func editModeMirrorsEditingVocab() {
        let state = AddVocabFeature.State(editing: makeVocab(word: "quick", meaning: "빠른", partOfSpeech: .adj))
        #expect(state.isEditing)
        #expect(state.title == "Edit a word")
        #expect(state.saveButtonTitle == String(localized: "수정"))
        #expect(state.word == "quick")
        #expect(state.meaning == "빠른")
        #expect(state.partOfSpeech == .adj)
    }

    /// 품사 정보가 없으면 첫 세그먼트로 떨어진다
    @Test func editModeWithoutPartOfSpeechSelectsFirstSegment() {
        let state = AddVocabFeature.State(editing: makeVocab(word: "x", meaning: "y", partOfSpeech: nil))
        #expect(state.partOfSpeech == PartOfSpeech.allCases[0])
    }

    @Test func trimmedValuesAndSelectedPartOfSpeechAreSaved() async {
        let saved = LockIsolated<[[String]]>([])
        let store = makeStore {
            $0.add = { word, meaning, partOfSpeech in
                saved.withValue { $0.append([word, meaning, partOfSpeech.rawValue]) }
            }
        }
        await fill(store, word: " apple ", meaning: " 사과 ", partOfSpeech: .adv)
        await store.send(.saveButtonTapped) { $0.saveStatus = .saving }
        #expect(!store.state.canSave)
        await store.receive(\.saveResponse) {
            $0.saveStatus = .idle
            $0.word = ""
            $0.meaning = ""
            $0.partOfSpeech = PartOfSpeech.allCases[0]
            $0.toast = String(localized: "단어가 추가 되었습니다.")
        }
        #expect(saved.value == [["apple", "사과", "adv"]])
        #expect(!store.state.canSave)

        await store.send(.toastDismissed) {
            $0.toast = nil
        }
        await store.finish()
    }

    @Test func addFailureKeepsFormAndRetryClearsItOnlyAfterSave() async {
        let fails = LockIsolated(true)
        let reportCount = LockIsolated(0)
        let store = makeStore {
            $0.add = { _, _, _ in if fails.value { throw CocoaError(.fileWriteOutOfSpace) } }
            $0.reportError = { _ in reportCount.withValue { $0 += 1 } }
        }
        await fill(store, word: "apple", meaning: "사과", partOfSpeech: .adv)
        await store.send(.saveButtonTapped) { $0.saveStatus = .saving }
        await store.receive(\.saveResponse) {
            $0.saveStatus = .idle
            $0.alert = self.saveFailure
        }
        #expect(store.state.canSave)
        #expect(reportCount.value == 1)

        fails.setValue(false)
        await store.send(.alert(.dismiss)) {
            $0.alert = nil
        }
        await store.send(.saveButtonTapped) { $0.saveStatus = .saving }
        await store.receive(\.saveResponse) {
            $0.saveStatus = .idle
            $0.word = ""
            $0.meaning = ""
            $0.partOfSpeech = PartOfSpeech.allCases[0]
            $0.toast = String(localized: "단어가 추가 되었습니다.")
        }
        #expect(!store.state.canSave)
        #expect(reportCount.value == 1)
        await store.finish()
    }

    @Test func editFailureDoesNotFinishAndSameInputCanRetry() async {
        let word = makeVocab(word: "old", meaning: "뜻", partOfSpeech: .noun)
        let fails = LockIsolated(true)
        let updated = LockIsolated<[[String]]>([])
        let store = makeStore(editing: word) {
            $0.update = { id, word, meaning, partOfSpeech in
                if fails.value { throw CocoaError(.fileWriteOutOfSpace) }
                updated.withValue { $0.append([id.uuidString, word, meaning, partOfSpeech.rawValue]) }
            }
            $0.reportError = { _ in }
        }
        await store.send(.binding(.set(\.word, "new"))) {
            $0.word = "new"
        }

        await store.send(.saveButtonTapped) { $0.saveStatus = .saving }
        await store.receive(\.saveResponse) {
            $0.saveStatus = .idle
            $0.alert = self.saveFailure
        }

        fails.setValue(false)
        await store.send(.alert(.dismiss)) {
            $0.alert = nil
        }
        await store.send(.saveButtonTapped) { $0.saveStatus = .saving }
        await store.receive(\.saveResponse) { $0.saveStatus = .idle }
        await store.receive(\.delegate.editCompleted)
        #expect(updated.value == [[word.id.uuidString, "new", "뜻", "noun"]])
        await store.finish()
    }

    private func makeVocab(word: String, meaning: String, partOfSpeech: PartOfSpeech?) -> Vocab {
        Vocab(id: UUID(), word: word, meaning: meaning, bookType: .myBook, level: nil,
              partOfSpeech: partOfSpeech, sourceWordId: nil, createAt: testBase)
    }

    private func makeStore(
        editing vocab: Vocab? = nil, _ update: (inout AddVocabClient) -> Void = { _ in }
    ) -> TestStoreOf<AddVocabFeature> {
        TestStore(initialState: AddVocabFeature.State(editing: vocab)) {
            AddVocabFeature()
        } withDependencies: {
            update(&$0.addVocabClient)
        }
    }

    private func fill(
        _ store: TestStoreOf<AddVocabFeature>, word: String, meaning: String, partOfSpeech: PartOfSpeech
    ) async {
        await store.send(.binding(.set(\.word, word))) {
            $0.word = word
        }
        await store.send(.binding(.set(\.meaning, meaning))) {
            $0.meaning = meaning
        }
        await store.send(.binding(.set(\.partOfSpeech, partOfSpeech))) {
            $0.partOfSpeech = partOfSpeech
        }
    }
}
