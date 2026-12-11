import CoreData
@testable import Danogotchi
import Foundation
import RxCocoa
import RxSwift
import Testing

@MainActor
final class AddVocabViewModelTests {
    @Test func saveIsEnabledOnlyWhenTrimmedWordAndMeaningAreNonEmpty() throws {
        let screen = try AddVocabTestScreen()
        #expect(screen.isValid == false)

        screen.word.accept("  apple ")
        #expect(screen.isValid == false)
        screen.meaning.accept("   ")
        #expect(screen.isValid == false)
        screen.meaning.accept(" 사과 ")
        #expect(screen.isValid == true)
        screen.word.accept("\n")
        #expect(screen.isValid == false)
    }

    @Test func addModeHasNoInitialForm() throws {
        #expect(try (AddVocabTestScreen().initialForm) == nil)
        #expect(try !(AddVocabTestScreen().isEditing))
    }

    @Test func editModeMirrorsEditingVocab() throws {
        let adjective = makeVocab(word: "quick", meaning: "빠른", partOfSpeech: .adj)
        let editing = try AddVocabTestScreen(editing: adjective)
        #expect(editing.isEditing)
        #expect(editing.initialForm?.word == "quick")
        #expect(editing.initialForm?.meaning == "빠른")
        #expect(editing.initialForm?.partOfSpeechIndex == PartOfSpeech.allCases.firstIndex(of: .adj))
    }

    /// 품사 정보가 없으면 첫 세그먼트로 떨어진다
    @Test func editModeWithoutPartOfSpeechSelectsFirstSegment() throws {
        let untyped = try AddVocabTestScreen(editing: makeVocab(word: "x", meaning: "y", partOfSpeech: nil))
        #expect(untyped.initialForm?.partOfSpeechIndex == 0)
    }

    @Test func trimmedValuesAndSelectedPartOfSpeechAreSaved() throws {
        let screen = try AddVocabTestScreen()
        screen.word.accept(" apple ")
        screen.meaning.accept(" 사과 ")
        try screen.segment.accept(#require(PartOfSpeech.allCases.firstIndex(of: .adv)))

        screen.save.accept(())

        let saved = try screen.books.fetchVocabs(inBookId: screen.myBook.id)
        #expect(saved.map(\.word) == ["apple"])
        #expect(saved.first?.meaning == "사과")
        #expect(saved.first?.partOfSpeech == .adv)
        #expect(screen.resets == 1)
        #expect(screen.isValid == false)
    }

    private func makeVocab(word: String, meaning: String, partOfSpeech: PartOfSpeech?) -> Vocab {
        Vocab(id: UUID(), word: word, meaning: meaning, bookType: .myBook, level: nil,
              partOfSpeech: partOfSpeech, sourceWordId: nil, createAt: testBase)
    }
}

@MainActor
private final class AddVocabTestScreen {
    let books: DefaultVocabBookRepository
    let myBook: VocabBook
    let word = PublishRelay<String>()
    let meaning = PublishRelay<String>()
    let segment = PublishRelay<Int>()
    let save = PublishRelay<Void>()
    private(set) var isValid: Bool?
    private(set) var resets = 0
    private let viewModel: AddVocabViewModel
    private let bag = DisposeBag()

    var initialForm: (word: String, meaning: String, partOfSpeechIndex: Int)? { viewModel.initialForm }
    var isEditing: Bool { viewModel.isEditing }

    init(editing: Vocab? = nil) throws {
        let context = makeInMemoryContext()
        books = DefaultVocabBookRepository(context: context)
        myBook = try books.createBook(title: "my", bookType: .myBook, level: nil)
        viewModel = AddVocabViewModel(
            addVocabUseCase: DefaultAddVocabUseCase(vocabBookRepository: books, analytics: NoopAnalyticsTracker()),
            updateVocabUseCase: DefaultUpdateVocabUseCase(vocabRepository: DefaultVocabRepository(context: context)),
            editingVocab: editing
        )
        let output = viewModel.transform(input: .init(
            wordTextField: word.asObservable(), meaningTextField: meaning.asObservable(),
            partOfSpeechSegment: segment.asObservable(), savedButtonTapped: save.asObservable()
        ))
        output.isValidSave.drive(onNext: { [weak self] in self?.isValid = $0 }).disposed(by: bag)
        output.resetTrigger.emit(onNext: { [weak self] in self?.resets += 1 }).disposed(by: bag)
    }
}
