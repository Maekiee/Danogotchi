import ComposableArchitecture
import Domain
import Foundation

@Reducer
public struct EggSelectionFeature {
    @ObservableState
    public struct State: Equatable, Sendable {
        static let slotCount = 9

        var selectedType: PetType?

        var eggs: [EggItem] {
            let types = PetType.allCases
            return (0..<Self.slotCount).map { index in
                let type = index < types.count ? types[index] : nil
                return EggItem(index: index, petType: type, isSelected: type != nil && type == selectedType)
            }
        }

        var isNextEnabled: Bool { selectedType != nil }
    }

    public enum Action {
        case eggTapped(EggItem)
        case nextButtonTapped
        case delegate(Delegate)

        @CasePathable
        public enum Delegate: Equatable {
            case selected(PetType)
        }
    }

    public var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case let .eggTapped(egg):
                guard let type = egg.petType else { return .none }
                state.selectedType = type
                return .none

            case .nextButtonTapped:
                guard let type = state.selectedType else { return .none }
                return .send(.delegate(.selected(type)))

            case .delegate:
                return .none
            }
        }
    }
}
