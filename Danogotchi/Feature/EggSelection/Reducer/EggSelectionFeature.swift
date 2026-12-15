import ComposableArchitecture
import Foundation

@Reducer
struct EggSelectionFeature {
    @ObservableState
    struct State: Equatable {
        static let slotCount = 9

        var selectedType: PetType?

        /// 펫 종류가 모자란 칸은 준비중으로 채운다
        var eggs: [EggItem] {
            let types = PetType.allCases
            return (0..<Self.slotCount).map { index in
                let type = index < types.count ? types[index] : nil
                return EggItem(index: index, petType: type, isSelected: type != nil && type == selectedType)
            }
        }

        var isNextEnabled: Bool { selectedType != nil }
    }

    enum Action {
        case eggTapped(EggItem)
        case nextButtonTapped
        case delegate(Delegate)

        @CasePathable
        enum Delegate: Equatable {
            case selected(PetType)
        }
    }

    var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case let .eggTapped(egg):
                // 준비중인 칸은 골라지지 않는다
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
