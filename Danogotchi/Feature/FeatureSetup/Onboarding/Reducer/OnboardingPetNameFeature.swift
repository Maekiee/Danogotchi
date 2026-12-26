import ComposableArchitecture
import Domain
import FeatureSupport
import Foundation

@Reducer
public struct OnboardingPetNameFeature {
    @ObservableState
    public struct State: Equatable, Sendable {
        enum SaveStatus: Equatable { case idle, saving }

        let petType: PetType
        var name = ""
        var saveStatus = SaveStatus.idle
        @Presents var alert: AlertState<Never>?

        var validName: String? { Pet.validName(name) }

        var errorMessage: String? {
            Pet.isNameTooLong(name) ? String(localized: "이름은 \(Pet.maxNameLength)자까지 지을 수 있어요") : nil
        }

        var isDoneEnabled: Bool { validName != nil }
    }

    public enum Action: BindableAction {
        case binding(BindingAction<State>)
        case doneButtonTapped
        case createResponse(Result<Void, Error>)
        case alert(PresentationAction<Never>)
        case delegate(Delegate)

        @CasePathable
        public enum Delegate: Equatable {
            case finished
        }
    }

    @Dependency(\.onboardingClient) var client

    public var body: some ReducerOf<Self> {
        BindingReducer()
        Reduce { state, action in
            switch action {
            case .doneButtonTapped:
                guard let name = state.validName, state.saveStatus == .idle else { return .none }
                state.saveStatus = .saving
                return .run { [client, type = state.petType] send in
                    await send(.createResponse(Result { try await client.createPet(type, name) }))
                }

            case .createResponse(.success):
                state.saveStatus = .idle
                return .send(.delegate(.finished))

            case let .createResponse(.failure(error)):
                state.saveStatus = .idle
                client.reportError(error)
                state.alert = .notice(TextState("잠시 후 다시 시도해주세요"))
                return .none

            case .binding, .alert, .delegate:
                return .none
            }
        }
        .ifLet(\.$alert, action: \.alert)
    }
}
