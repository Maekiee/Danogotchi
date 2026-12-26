import ComposableArchitecture
import DesignSystem
import Domain
import Foundation
import OSLog
import Util

/// 펫 화면: 상태 정산, 돌보기, 레벨업, 부활, 날씨 배경
@Reducer
struct PetFeature {
    static let weatherRefreshInterval: TimeInterval = 30 * 60

    @ObservableState
    struct State: Equatable {
        enum WeatherStatus: Equatable { case idle, loading }

        var info: PetStatus?
        var weatherType: WeatherType?
        var weatherStatus = WeatherStatus.idle
        var weatherFetchedAt: Date?
        var toast: String?
        @Presents var alert: AlertState<Action.Alert>?

        var moodTitle: String? {
            info.map { $0.pet.isDead ? String(localized: "세상을 떠났어요") : $0.mood.title }
        }
    }

    enum Action {
        case refresh
        case infoResponse(Result<PetStatus?, Error>)
        case weatherResponse(Result<WeatherType, Error>)
        case careButtonTapped(PetCareStat)
        case levelUpButtonTapped
        case levelDeltaButtonTapped(Int)
        case reviveButtonTapped
        case actionResponse(Result<PetActionResult?, Error>)
        case toastDismissed
        case closeButtonTapped
        case alert(PresentationAction<Alert>)
        case delegate(Delegate)

        enum Alert {
            case confirmButtonTapped
        }

        @CasePathable
        enum Delegate: Equatable {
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
                guard state.weatherStatus == .idle, !isWeatherFresh else { return fetchInfo }
                state.weatherStatus = .loading
                return .merge(fetchInfo, .run { [client] send in
                    await send(.weatherResponse(Result { try await client.fetchWeather() }))
                })

            case let .infoResponse(.success(info)):
                state.info = info ?? state.info
                return .none

            case let .infoResponse(.failure(error)):
                client.reportError(error)
                state.toast = String(localized: "상태를 불러오지 못했어요. 다시 시도해주세요.")
                return .none

            case let .weatherResponse(.success(type)):
                state.weatherStatus = .idle
                state.weatherType = type
                state.weatherFetchedAt = now
                return .none

            case let .weatherResponse(.failure(error)):
                state.weatherStatus = .idle
                AppLogger.network.failure("현재 날씨 조회 실패", error)
                client.reportError(error)
                return .none

            case let .careButtonTapped(stat):
                return perform { try await $0.care(stat) }

            case .levelUpButtonTapped:
                return perform { try await $0.levelUp() }

            case let .levelDeltaButtonTapped(delta):
                return perform { try await $0.adjustLevel(delta) }

            case .reviveButtonTapped:
                state.alert = .revive
                return .none

            case .alert(.presented(.confirmButtonTapped)):
                return perform { try await $0.revive() }

            case let .actionResponse(.success(result)):
                guard let result else { return .none }
                state.info = result.info
                if let rejection = result.rejection {
                    state.toast = Self.message(for: rejection)
                }
                return .none

            case let .actionResponse(.failure(error)):
                client.reportError(error)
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
            ButtonState(role: .destructive, action: .confirmButtonTapped) { TextState("확인") }
        } message: {
            TextState("경험치가 일부 차감돼요. 부활할까요?")
        }
    }
}
