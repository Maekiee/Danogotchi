import ComposableArchitecture
import Foundation

@Reducer
struct OnboardingPetNameFeature {
    @ObservableState
    struct State: Equatable {
        static let maxNameLength = 10

        let petType: PetType
        var name = ""
        var isSaving = false
        @Presents var alert: AlertState<Never>?

        /// 앞뒤 공백을 뺀 이름이 1자 이상 상한 이하일 때만 값이 있다
        var validName: String? {
            let name = trimmedName
            guard !name.isEmpty, name.count <= Self.maxNameLength else { return nil }
            return name
        }

        var errorMessage: String? {
            trimmedName.count > Self.maxNameLength ? String(localized: "이름은 \(Self.maxNameLength)자까지 지을 수 있어요") : nil
        }

        var isDoneEnabled: Bool { validName != nil }

        private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
    }

    enum Action: BindableAction {
        case binding(BindingAction<State>)
        case doneButtonTapped
        case createResponse(Result<Void, Error>)
        case alert(PresentationAction<Never>)
        case delegate(Delegate)

        @CasePathable
        enum Delegate: Equatable {
            case finished
        }
    }

    @Dependency(\.onboardingClient) var client

    var body: some ReducerOf<Self> {
        BindingReducer()
        Reduce { state, action in
            switch action {
            case .doneButtonTapped:
                guard let name = state.validName, !state.isSaving else { return .none }
                state.isSaving = true
                return .run { [client, type = state.petType] send in
                    await send(.createResponse(Result { try await client.createPet(type, name) }))
                }

            case .createResponse(.success):
                state.isSaving = false
                return .send(.delegate(.finished))

            case .createResponse(.failure):
                state.isSaving = false
                state.alert = .notice(TextState("잠시 후 다시 시도해주세요"))
                return .none

            case .binding, .alert, .delegate:
                return .none
            }
        }
        .ifLet(\.$alert, action: \.alert)
    }
}
