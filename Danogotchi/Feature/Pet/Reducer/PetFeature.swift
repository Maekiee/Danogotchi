import ComposableArchitecture
import Foundation

/// 펫 화면: 상태 정산, 돌보기, 레벨업, 부활, 날씨 배경
@Reducer
struct PetFeature {
    static let weatherRefreshInterval: TimeInterval = 30 * 60

    @ObservableState
    struct State: Equatable {
        var info: PetDisplayInfo?
        var weatherType: WeatherType?
        var isWeatherLoading = false
        var weatherFetchedAt: Date?
        var toast: String?
        @Presents var alert: AlertState<Action.Alert>?
    }

    enum Action {
        case refresh
        case infoResponse(Result<PetDisplayInfo?, Error>)
        case weatherResponse(WeatherType?)
        case careTapped(PetCareStat)
        case levelUpTapped
        case levelDeltaTapped(Int)
        case reviveTapped
        case actionResponse(Result<PetActionResult?, Error>)
        case toastDismissed
        case closeButtonTapped
        case alert(PresentationAction<Alert>)
        case delegate(Delegate)

        enum Alert {
            case reviveConfirmed
        }

        @CasePathable
        enum Delegate {
            case close
        }
    }

    @Dependency(\.petClient) var client
    @Dependency(\.date.now) var now

    var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .refresh:
                let fetchInfo = Effect<Action>.run { [client] send in
                    await send(.infoResponse(Result { try await client.fetchInfo() }))
                }
                let isWeatherFresh = state.weatherFetchedAt.map { now.timeIntervalSince($0) < Self.weatherRefreshInterval } ?? false
                guard !state.isWeatherLoading, !isWeatherFresh else { return fetchInfo }
                state.isWeatherLoading = true
                return .merge(fetchInfo, .run { [client] send in
                    do {
                        try await send(.weatherResponse(client.fetchWeather()))
                    } catch {
                        client.reportError(error)
                        await send(.weatherResponse(nil))
                    }
                })

            case let .infoResponse(.success(info)):
                state.info = info ?? state.info
                return .none

            case .infoResponse(.failure):
                state.toast = String(localized: "상태를 불러오지 못했어요. 다시 시도해주세요.")
                return .none

            case let .weatherResponse(type):
                state.isWeatherLoading = false
                state.weatherType = type ?? state.weatherType
                if type != nil { state.weatherFetchedAt = now }
                return .none

            case let .careTapped(stat):
                return perform { try await $0.care(stat) }

            case .levelUpTapped:
                return perform { try await $0.levelUp() }

            case let .levelDeltaTapped(delta):
                return perform { try await $0.adjustLevel(delta) }

            case .reviveTapped:
                state.alert = .revive
                return .none

            case .alert(.presented(.reviveConfirmed)):
                return perform { try await $0.revive() }

            case let .actionResponse(.success(result)):
                guard let result else { return .none }
                state.info = result.info
                if let rejection = result.rejection {
                    state.toast = Self.message(for: rejection)
                }
                return .none

            case .actionResponse(.failure):
                state.toast = String(localized: "저장하지 못했어요. 다시 시도해주세요.")
                return .none

            case .toastDismissed:
                state.toast = nil
                return .none

            case .closeButtonTapped:
                return .send(.delegate(.close))

            case .alert, .delegate:
                return .none
            }
        }
        .ifLet(\.$alert, action: \.alert)
    }

    private func perform(
        _ operation: @escaping @Sendable (PetClient) async throws -> PetActionResult?
    ) -> Effect<Action> {
        .run { [client] send in
            await send(.actionResponse(Result { try await operation(client) }))
        }
    }

    private static func message(for rejection: PetActionRejection) -> String {
        switch rejection {
        case .alreadyFull:
            String(localized: "이미 충분해요")
        case .dead:
            String(localized: "먼저 부활시켜 주세요")
        case .notEnoughExperience:
            String(localized: "경험치가 부족해요")
        case .alive:
            String(localized: "아직 건강해요")
        }
    }
}

extension AlertState where Action == PetFeature.Action.Alert {
    static var revive: Self {
        Self {
            TextState("부활")
        } actions: {
            ButtonState(role: .cancel) { TextState("취소") }
            ButtonState(role: .destructive, action: .reviveConfirmed) { TextState("확인") }
        } message: {
            TextState("경험치가 일부 차감돼요. 부활할까요?")
        }
    }
}
