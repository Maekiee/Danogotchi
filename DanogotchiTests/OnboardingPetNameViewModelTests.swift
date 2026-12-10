import CoreData
@testable import Danogotchi
import RxCocoa
import RxSwift
import XCTest

@MainActor
final class OnboardingPetNameViewModelTests: XCTestCase {
    private let maxLength = 10
    private let tooLongMessage = String(localized: "이름은 \(10)자까지 지을 수 있어요")

    func test_emptyInputShowsNoGuidanceAndLocksDone() {
        let screen = PetNameTestScreen()
        for input in ["   ", "", "\n\t "] {
            screen.name.accept(input)
            XCTAssertEqual(screen.errors.last, .some(nil), input)
            XCTAssertEqual(screen.isDoneEnabled, false, input)
        }
        XCTAssertEqual(screen.errors.count, 4)
    }

    func test_singleCharacterUnlocksDone() {
        let screen = PetNameTestScreen()
        screen.name.accept("싹")
        XCTAssertEqual(screen.errors.last, .some(nil))
        XCTAssertEqual(screen.isDoneEnabled, true)
    }

    func test_tooLongNameShowsLimitAndLocksDone() throws {
        let screen = PetNameTestScreen()
        screen.name.accept(String(repeating: "가", count: maxLength + 1))
        XCTAssertEqual(screen.errors.last, tooLongMessage)
        XCTAssertEqual(screen.isDoneEnabled, false)

        // 상한으로 줄이면 안내가 사라지고 버튼이 열린다
        screen.name.accept(String(repeating: "가", count: maxLength))
        // errors는 [String?] — 마지막 방출이 있고 그 값이 nil인지 확인
        XCTAssertNil(try XCTUnwrap(screen.errors.last))
        XCTAssertEqual(screen.isDoneEnabled, true)
    }

    func test_doneCreatesPetWithTrimmedNameAndNotifies() throws {
        let screen = PetNameTestScreen()
        screen.name.accept("  새싹이 ")
        screen.done.accept(())

        XCTAssertEqual(screen.created, 1)
        XCTAssertTrue(screen.alerts.isEmpty)
        let pet = try XCTUnwrap(screen.repository.readPet())
        XCTAssertEqual(pet.name, "새싹이")
        XCTAssertEqual(pet.type, .sprout)
        XCTAssertEqual(pet.state.satiety, PetState.initialStat)
    }

    func test_newlinesAndTabsAreTrimmedBeforeSaving() throws {
        let screen = PetNameTestScreen()
        screen.name.accept("\t\n 새싹이 \n")
        screen.done.accept(())
        XCTAssertEqual(try screen.repository.readPet()?.name, "새싹이")
    }

    /// 공백을 지운 뒤 길이를 재므로 앞뒤 공백은 상한에 포함되지 않는다
    func test_outerWhitespaceIsNotCountedTowardLimit() throws {
        let screen = PetNameTestScreen()
        let ten = String(repeating: "가", count: maxLength)
        screen.name.accept("  \(ten)  ")
        XCTAssertEqual(screen.errors.last, .some(nil))
        XCTAssertEqual(screen.isDoneEnabled, true)
        screen.done.accept(())
        XCTAssertEqual(try screen.repository.readPet()?.name, ten)
    }

    func test_innerWhitespaceIsKeptAndCounted() throws {
        let screen = PetNameTestScreen()
        // 9글자 + 공백 2개 = 11자라 상한을 넘는다
        screen.name.accept("가 나 다라마바사아자")
        XCTAssertEqual(screen.errors.last, tooLongMessage)
        XCTAssertEqual(screen.isDoneEnabled, false)

        screen.name.accept(" 새싹 이 ")
        screen.done.accept(())
        XCTAssertEqual(try screen.repository.readPet()?.name, "새싹 이")
    }

    func test_emojiAndComposedCharactersCountAsOne() {
        let screen = PetNameTestScreen()
        let emojis = String(repeating: "🐣", count: maxLength)
        screen.name.accept(emojis)
        XCTAssertEqual(screen.isDoneEnabled, true)
        screen.name.accept(emojis + "🐣")
        XCTAssertEqual(screen.errors.last, tooLongMessage)
        XCTAssertEqual(screen.isDoneEnabled, false)
        screen.name.accept("👩‍👩‍👧‍👦")
        XCTAssertEqual(screen.isDoneEnabled, true)
    }

    func test_doneWithInvalidNameDoesNothing() throws {
        let screen = PetNameTestScreen()
        screen.done.accept(())
        screen.name.accept(String(repeating: "a", count: maxLength + 1))
        screen.done.accept(())

        XCTAssertEqual(screen.created, 0)
        XCTAssertNil(try screen.repository.readPet())
    }

    func test_saveFailureAlertsAndSameInputCanRetry() throws {
        let screen = PetNameTestScreen()
        screen.name.accept("새싹이")
        screen.context.failsSave = true
        screen.done.accept(())
        XCTAssertEqual(screen.created, 0)
        XCTAssertEqual(screen.alerts, [String(localized: "잠시 후 다시 시도해주세요")])
        XCTAssertNil(try screen.repository.readPet())

        screen.context.failsSave = false
        screen.done.accept(())
        XCTAssertEqual(screen.created, 1)
        XCTAssertEqual(try screen.repository.readPet()?.name, "새싹이")
    }
}

@MainActor
private final class PetNameTestScreen {
    let context = makeFailingSaveContext()
    let repository: DefaultPetRepository
    let name = PublishRelay<String>()
    let done = PublishRelay<Void>()
    private(set) var errors: [String?] = []
    private(set) var isDoneEnabled: Bool?
    private(set) var created = 0
    private(set) var alerts: [String] = []
    private let viewModel: OnboardingPetNameViewModel
    private let bag = DisposeBag()

    init() {
        repository = DefaultPetRepository(context: context)
        viewModel = OnboardingPetNameViewModel(
            createPetUseCase: DefaultCreatePetUseCase(petRepository: repository, analytics: NoopAnalyticsTracker()),
            petType: .sprout
        )
        let output = viewModel.transform(input: .init(nameText: name.asObservable(), doneTapped: done.asObservable()))
        output.errorMessage.drive(onNext: { [weak self] in self?.errors.append($0) }).disposed(by: bag)
        output.isDoneEnabled.drive(onNext: { [weak self] in self?.isDoneEnabled = $0 }).disposed(by: bag)
        output.didCreatePet.emit(onNext: { [weak self] in self?.created += 1 }).disposed(by: bag)
        output.alertMessage.emit(onNext: { [weak self] in self?.alerts.append($0) }).disposed(by: bag)
    }
}
