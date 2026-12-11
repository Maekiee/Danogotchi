@testable import Danogotchi
import Foundation
import RxCocoa
import RxSwift
import Testing

@MainActor
final class EggSelectionViewModelTests {
    @Test func initialGridHasNineSlotsWithOnlyRealTypesSelectable() {
        let screen = EggSelectionTestScreen()
        let items = screen.items

        #expect(items.count == 9)
        #expect(items.map(\.index) == Array(0..<9))
        #expect(items.compactMap(\.petType) == PetType.allCases)
        #expect(items.filter(\.isComingSoon).count == (9 - PetType.allCases.count))
        // 초기 상태(선택 nil)에서 준비중 칸이 선택된 것처럼 보이면 안 된다
        #expect(!items.contains { $0.isSelected })
        #expect(screen.isNextEnabled == false)
    }

    @Test func comingSoonSlotCannotBeSelected() throws {
        let screen = EggSelectionTestScreen()
        let comingSoon = try #require(screen.items.first { $0.isComingSoon })

        screen.select.accept(comingSoon)
        screen.next.accept(())

        #expect(!screen.items.contains { $0.isSelected })
        #expect(screen.isNextEnabled == false)
        #expect(screen.selectedTypes.isEmpty)
    }

    @Test func selectingEggMarksOnlyThatSlotAndEnablesNext() throws {
        let screen = EggSelectionTestScreen()
        let sprout = try #require(screen.items.first { $0.petType == .sprout })

        screen.select.accept(sprout)

        #expect(screen.items.filter(\.isSelected).map(\.petType) == [.sprout])
        #expect(screen.isNextEnabled == true)
    }

    @Test func nextEmitsSelectedTypeOnlyAfterSelection() throws {
        let screen = EggSelectionTestScreen()
        screen.next.accept(())
        #expect(screen.selectedTypes.isEmpty)

        try screen.select.accept(#require(screen.items.first { $0.petType == .sprout }))
        screen.next.accept(())
        #expect(screen.selectedTypes == [.sprout])
    }
}

@MainActor
private final class EggSelectionTestScreen {
    let select = PublishRelay<EggItem>()
    let next = PublishRelay<Void>()
    private(set) var items: [EggItem] = []
    private(set) var isNextEnabled: Bool?
    private(set) var selectedTypes: [PetType] = []
    private let viewModel = EggSelectionViewModel()
    private let bag = DisposeBag()

    init() {
        let output = viewModel.transform(input: .init(itemSelected: select.asObservable(), nextTapped: next.asObservable()))
        output.eggItems.drive(onNext: { [weak self] in self?.items = $0 }).disposed(by: bag)
        output.isNextEnabled.drive(onNext: { [weak self] in self?.isNextEnabled = $0 }).disposed(by: bag)
        output.didSelectEgg.emit(onNext: { [weak self] in self?.selectedTypes.append($0) }).disposed(by: bag)
    }
}
