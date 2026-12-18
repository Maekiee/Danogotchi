import ComposableArchitecture
import OSLog
import SwiftUI

/// 루트: 시작 준비를 마치면 온보딩이나 메인을 보인다
@Reducer
struct AppFeature {
    /// 스플래시 같은 단계를 더할 자리
    @Reducer
    enum Phase {
        case preparing
        case failed
        case onboarding(OnboardingFlowFeature)
        case main(MainFeature)
    }

    @ObservableState
    struct State: Equatable {
        var phase: Phase.State = .preparing
        @Presents var alert: AlertState<Action.Alert>?
    }

    enum Action {
        case task
        case startResponse(Result<AppClient.Entry, Error>)
        case onboardingCompleted
        case phase(Phase.Action)
        case alert(PresentationAction<Alert>)

        enum Alert: Equatable {
            case retryTapped
        }
    }

    @Dependency(\.appClient) var client

    var body: some ReducerOf<Self> {
        Scope(state: \.phase, action: \.phase) {
            Phase.body
        }
        Reduce { state, action in
            switch action {
            case .task:
                // 루트 화면이 다시 만들어져도 준비는 한 번만 한다
                guard state.phase == .preparing else { return .none }
                return start()

            case .alert(.presented(.retryTapped)):
                state.phase = .preparing
                return start()

            case let .startResponse(.success(entry)):
                switch entry {
                case let .onboarding(hasSelectedTheme):
                    state.phase = .onboarding(OnboardingFlowFeature.State(hasSelectedTheme: hasSelectedTheme))
                case .main:
                    state.phase = .main(MainFeature.State())
                }
                return .none

            case let .startResponse(.failure(error)):
                AppLogger.database.error("앱 시작 데이터 준비 실패: \(String(describing: error), privacy: .public)")
                client.reportError(error)
                state.phase = .failed
                state.alert = .startFailed
                return .none

            case .phase(.onboarding(.delegate(.completed))):
                // 온보딩 → 메인만 교차 전환한다. 시작할 때는 바로 보인다
                // 동기 effect로 보내면 상태가 애니메이션 밖에서 반영되므로 run으로 보낸다
                return .run { send in
                    await send(.onboardingCompleted, animation: .easeInOut(duration: 0.3))
                }

            case .onboardingCompleted:
                state.phase = .main(MainFeature.State())
                return .none

            case .phase, .alert:
                return .none
            }
        }
        .ifLet(\.$alert, action: \.alert)
    }

    private func start() -> Effect<Action> {
        .run { [client] send in
            await send(.startResponse(Result { try await client.start() }))
        }
    }
}

extension AppFeature.Phase.State: Equatable {}

extension AlertState where Action == AppFeature.Action.Alert {
    fileprivate static var startFailed: Self {
        Self {
            TextState("데이터 준비 실패")
        } actions: {
            ButtonState(action: .retryTapped) { TextState("재시도") }
        } message: {
            TextState("데이터를 준비하지 못했어요. 다시 시도해주세요.")
        }
    }
}
