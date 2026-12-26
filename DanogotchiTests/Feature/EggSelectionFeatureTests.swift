import ComposableArchitecture
@testable import Domain
@testable import FeatureSetup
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
        await store.finish()
    }

    @Test func selectingEggMarksOnlyThatSlotAndEnablesNext() async throws {
        let store = TestStore(initialState: EggSelectionFeature.State()) { EggSelectionFeature() }
        let sprout = try #require(store.state.eggs.first { $0.petType == .sprout })
        await store.send(.eggTapped(sprout)) {
            $0.selectedType = .sprout
        }
        #expect(store.state.eggs.filter(\.isSelected).map(\.petType) == [.sprout])
        #expect(store.state.isNextEnabled)
        await store.finish()
    }

    @Test func nextEmitsSelectedTypeOnlyAfterSelection() async throws {
        let store = TestStore(initialState: EggSelectionFeature.State()) { EggSelectionFeature() }
        await store.send(.nextButtonTapped)
        try await store.send(.eggTapped(#require(store.state.eggs.first { $0.petType == .sprout }))) {
            $0.selectedType = .sprout
        }
        await store.send(.nextButtonTapped)
        await store.receive(\.delegate.selected, .sprout)
        await store.finish()
    }
}
