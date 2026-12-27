import ComposableArchitecture
import Domain
import FeatureSetup
import FeatureSupport
import OSLog
import SwiftUI
import Util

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
        case appeared
        case startResponse(Result<OnboardingProgress, Error>)
        case onboardingCompleted
        case phase(Phase.Action)
        case alert(PresentationAction<Alert>)

        enum Alert: Equatable {
            case retryButtonTapped
        }
    }

    @Dependency(\.appClient) var client
    @Dependency(\.continuousClock) var clock

    var body: some ReducerOf<Self> {
        Scope(\.phase, action: \.phase) {
            Phase.body
        }
        Reduce { state, action in
            switch action {
            case .appeared:
                guard state.phase == .preparing else { return .none }
                return start()

            case .alert(.presented(.retryButtonTapped)):
                state.phase = .preparing
                return start(after: .alertDismissal)

            case let .startResponse(.success(progress)):
                switch progress {
                case .needsTheme:
                    state.phase = .onboarding(OnboardingFlowFeature.State(hasSelectedTheme: false))
                case .needsPet:
                    state.phase = .onboarding(OnboardingFlowFeature.State(hasSelectedTheme: true))
                case .completed:
                    state.phase = .main(MainFeature.State())
                }
                return finishStart()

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
        .run { [client, clock] send in
            if let delay { try await clock.sleep(for: delay) }
            await send(.startResponse(Result {
                try await client.prepareDatabase()
                return try await client.fetchOnboardingProgress()
            }))
        }
    }

    /// 화면을 막지 않는 뒷정리, 실패해도 앱은 그대로 시작
    private func finishStart() -> Effect<Action> {
        .run { [client] _ in
            do {
                try await client.recordStoreContext()
            } catch {
                AppLogger.database.failure("크래시 맥락 읽기 실패", error)
                client.reportError(error)
            }
            do {
                try await client.refreshReminder()
            } catch {
                AppLogger.push.failure("학습 알림 재예약 실패", error)
                client.reportError(error)
            }
        }
    }
}

extension AppFeature.Phase.State: Equatable {}

extension AlertState where Action == AppFeature.Action.Alert {
    fileprivate static var startFailed: Self {
        Self {
            TextState("데이터 준비 실패")
        } actions: {
            ButtonState(action: .retryButtonTapped) { TextState("재시도") }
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
