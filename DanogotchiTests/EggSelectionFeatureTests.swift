import ComposableArchitecture
@testable import Danogotchi
import Foundation
import Testing

@MainActor
final class EggSelectionFeatureTests {
    @Test func initialGridHasNineSlotsWithOnlyRealTypesSelectable() {
        let state = EggSelectionFeature.State()
        let eggs = state.eggs
        #expect(eggs.count == 9)
        #expect(eggs.map(\.index) == Array(0..<9))
        #expect(eggs.compactMap(\.petType) == PetType.allCases)
        #expect(eggs.filter(\.isComingSoon).count == (9 - PetType.allCases.count))
        // 초기 상태(선택 nil)에서 준비중 칸이 선택된 것처럼 보이면 안 된다
        #expect(!eggs.contains { $0.isSelected })
        #expect(!state.isNextEnabled)
    }

    @Test func comingSoonSlotCannotBeSelected() async throws {
        let store = TestStore(initialState: EggSelectionFeature.State()) { EggSelectionFeature() }
        let comingSoon = try #require(store.state.eggs.first { $0.isComingSoon })
        await store.send(.eggTapped(comingSoon))
        await store.send(.nextButtonTapped)
        #expect(!store.state.eggs.contains { $0.isSelected })
        #expect(!store.state.isNextEnabled)
    }

    @Test func selectingEggMarksOnlyThatSlotAndEnablesNext() async throws {
        let store = TestStore(initialState: EggSelectionFeature.State()) { EggSelectionFeature() }
        let sprout = try #require(store.state.eggs.first { $0.petType == .sprout })
        await store.send(.eggTapped(sprout)) {
            $0.selectedType = .sprout
        }
        #expect(store.state.eggs.filter(\.isSelected).map(\.petType) == [.sprout])
        #expect(store.state.isNextEnabled)
    }

    @Test func nextEmitsSelectedTypeOnlyAfterSelection() async throws {
        let store = TestStore(initialState: EggSelectionFeature.State()) { EggSelectionFeature() }
        // 고르기 전에는 아무것도 보내지 않는다(보내면 받지 않은 액션으로 실패한다)
        await store.send(.nextButtonTapped)
        try await store.send(.eggTapped(#require(store.state.eggs.first { $0.petType == .sprout }))) {
            $0.selectedType = .sprout
        }
        await store.send(.nextButtonTapped)
        await store.receive(\.delegate.selected, .sprout)
    }
}
