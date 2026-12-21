import ComposableArchitecture
import CoreData
@testable import Danogotchi
import Testing

@MainActor
final class AddVocabFeatureTests {
    @Test func saveIsEnabledOnlyWhenTrimmedWordAndMeaningAreNonEmpty() async throws {
        let fixture = try Fixture()
        #expect(!fixture.state.canSave)
        await fixture.store.send(.binding(.set(\.word, "  apple "))) {
            $0.word = "  apple "
        }
        #expect(!fixture.state.canSave)
        await fixture.store.send(.binding(.set(\.meaning, "   "))) {
            $0.meaning = "   "
        }
        #expect(!fixture.state.canSave)
        await fixture.store.send(.binding(.set(\.meaning, " 사과 "))) {
            $0.meaning = " 사과 "
        }
        #expect(fixture.state.canSave)
        await fixture.store.send(.binding(.set(\.word, "\n"))) {
            $0.word = "\n"
        }
        #expect(!fixture.state.canSave)
    }

    @Test func addModeHasNoInitialForm() {
        let state = AddVocabFeature.State()
        #expect(!state.isEditing)
        #expect(state.word.isEmpty)
        #expect(state.meaning.isEmpty)
        #expect(state.partOfSpeech == PartOfSpeech.allCases[0])
    }

    @Test func editModeMirrorsEditingVocab() {
        let state = AddVocabFeature.State(editing: makeVocab(word: "quick", meaning: "빠른", partOfSpeech: .adj))
        #expect(state.isEditing)
        #expect(state.word == "quick")
        #expect(state.meaning == "빠른")
        #expect(state.partOfSpeech == .adj)
    }

    /// 품사 정보가 없으면 첫 세그먼트로 떨어진다
    @Test func editModeWithoutPartOfSpeechSelectsFirstSegment() {
        let state = AddVocabFeature.State(editing: makeVocab(word: "x", meaning: "y", partOfSpeech: nil))
        #expect(state.partOfSpeech == PartOfSpeech.allCases[0])
    }

    @Test func trimmedValuesAndSelectedPartOfSpeechAreSaved() async throws {
        let fixture = try Fixture()
        await fixture.fill(word: " apple ", meaning: " 사과 ", partOfSpeech: .adv)
        await fixture.store.send(.saveButtonTapped) { $0.isSaving = true }
        #expect(!fixture.state.canSave)
        await fixture.store.receive(\.saveResponse) {
            $0.isSaving = false
            $0.word = ""
            $0.meaning = ""
            $0.partOfSpeech = PartOfSpeech.allCases[0]
            $0.toast = String(localized: "단어가 추가 되었습니다.")
        }

        let saved = try fixture.books.fetchVocabs(inBookId: fixture.myBook.id)
        #expect(saved.map(\.word) == ["apple"])
        #expect(saved.first?.meaning == "사과")
        #expect(saved.first?.partOfSpeech == .adv)
        #expect(!fixture.state.canSave)

        await fixture.store.send(.toastDismissed) {
            $0.toast = nil
        }
    }

    @Test func addFailureKeepsFormAndRetryClearsItOnlyAfterSave() async throws {
        let fixture = try Fixture()
        await fixture.fill(word: "apple", meaning: "사과", partOfSpeech: .adv)
        fixture.context.failsSave = true
        await fixture.store.send(.saveButtonTapped) { $0.isSaving = true }
        await fixture.store.receive(\.saveResponse) {
            $0.isSaving = false
            $0.alert = .notice(TextState("저장하지 못했어요. 다시 시도해주세요."))
        }
        #expect(fixture.state.canSave)
        #expect(try fixture.books.fetchVocabs(inBookId: fixture.myBook.id).isEmpty)

        fixture.context.failsSave = false
        await fixture.store.send(.alert(.dismiss)) {
            $0.alert = nil
        }
        await fixture.store.send(.saveButtonTapped) { $0.isSaving = true }
        await fixture.store.receive(\.saveResponse) {
            $0.isSaving = false
            $0.word = ""
            $0.meaning = ""
            $0.partOfSpeech = PartOfSpeech.allCases[0]
            $0.toast = String(localized: "단어가 추가 되었습니다.")
        }
        #expect(!fixture.state.canSave)
        #expect(try (fixture.books.fetchVocabs(inBookId: fixture.myBook.id).map(\.word)) == ["apple"])
    }

    @Test func editFailureDoesNotFinishAndSameInputCanRetry() async throws {
        let context = makeFailingSaveContext()
        let words = DefaultVocabRepository(context: context)
        let word = try words.createVocab(vocab: "old", meaning: "뜻")
        let fixture = try Fixture(context: context, editing: word)
        await fixture.store.send(.binding(.set(\.word, "new"))) {
            $0.word = "new"
        }

        context.failsSave = true
        await fixture.store.send(.saveButtonTapped) { $0.isSaving = true }
        await fixture.store.receive(\.saveResponse) {
            $0.isSaving = false
            $0.alert = .notice(TextState("저장하지 못했어요. 다시 시도해주세요."))
        }
        #expect(try (words.readVocab(id: word.id)?.word) == "old")

        context.failsSave = false
        await fixture.store.send(.alert(.dismiss)) {
            $0.alert = nil
        }
        await fixture.store.send(.saveButtonTapped) { $0.isSaving = true }
        await fixture.store.receive(\.saveResponse) { $0.isSaving = false }
        await fixture.store.receive(\.delegate.editCompleted)
        #expect(try (words.readVocab(id: word.id)?.word) == "new")
    }

    private func makeVocab(word: String, meaning: String, partOfSpeech: PartOfSpeech?) -> Vocab {
        Vocab(id: UUID(), word: word, meaning: meaning, bookType: .myBook, level: nil,
              partOfSpeech: partOfSpeech, sourceWordId: nil, createAt: testBase)
    }
}

@MainActor
private final class Fixture {
    let context: FailingSaveContext
    let books: DefaultVocabBookRepository
    let myBook: VocabBook
    let store: TestStoreOf<AddVocabFeature>

    var state: AddVocabFeature.State { store.state }

    init(context: FailingSaveContext? = nil, editing: Vocab? = nil) throws {
        let context = context ?? makeFailingSaveContext()
        self.context = context
        let books = DefaultVocabBookRepository(context: context)
        self.books = books
        myBook = try books.createBook(title: "my", bookType: .myBook, level: nil)
        let client = AddVocabClient.live(
            addVocabUseCase: DefaultAddVocabUseCase(vocabBookRepository: books, analytics: NoopAnalyticsTracker()),
            updateVocabUseCase: DefaultUpdateVocabUseCase(vocabRepository: DefaultVocabRepository(context: context))
        )
        store = TestStore(initialState: AddVocabFeature.State(editing: editing)) {
            AddVocabFeature()
        } withDependencies: {
            $0.addVocabClient = client
        }
    }

    func fill(word: String, meaning: String, partOfSpeech: PartOfSpeech) async {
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
