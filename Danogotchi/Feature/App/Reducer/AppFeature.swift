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
    @Dependency(\.continuousClock) var clock

    var body: some ReducerOf<Self> {
        Scope(state: \.phase, action: \.phase) {
            Phase.body
        }
        Reduce { state, action in
            switch action {
            case .task:
                guard state.phase == .preparing else { return .none }
                return start()

            case .alert(.presented(.retryTapped)):
                state.phase = .preparing
                return start(after: .alertDismissal)

            case let .startResponse(.success(entry)):
                switch entry {
                case let .onboarding(hasSelectedTheme):
                    state.phase = .onboarding(OnboardingFlowFeature.State(hasSelectedTheme: hasSelectedTheme))
                case .main:
                    state.phase = .main(MainFeature.State())
                }
                return .none

            case let .startResponse(.failure(error)):
                AppLogger.database.failure("앱 시작 데이터 준비 실패", error)
                client.reportError(error)
                state.phase = .failed
                state.alert = .startFailed
                return .none

            case .phase(.onboarding(.delegate(.completed))):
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

    private func start(after delay: Duration? = nil) -> Effect<Action> {
        .run { [client] send in
            if let delay { try await clock.sleep(for: delay) }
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

extension AppFeature.State {
    var visibleScreen: VisibleScreen? {
        switch phase {
        case .preparing, .failed: nil
        case let .onboarding(state): state.visibleScreen
        case let .main(state): state.visibleScreen
        }
    }
}
