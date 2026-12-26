import ComposableArchitecture
import Domain
import FeatureSupport
import Foundation

/// 설정 목록: 학습 알림, 화면 모드, 메뉴
@Reducer
public struct SettingFeature {
    @ObservableState
    public struct State: Equatable, Sendable {
        var appInfo: AppInfo?
        var isReminderOn = false
        var appearanceMode = AppearanceMode.system
        @Presents var alert: AlertState<Never>?
    }

    public enum Action {
        case appeared
        case reminderToggled(Bool)
        case reminderResponse(Result<Void, Error>)
        case appearanceModeSelected(AppearanceMode)
        case menuTapped(SettingMenu.Action)
        case closeButtonTapped
        case alert(PresentationAction<Never>)
        case delegate(Delegate)

        @CasePathable
        public enum Delegate: Equatable {
            case menuTapped(SettingMenu.Action)
            case close
        }
    }

    @Dependency(\.settingClient) var client

    public var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .appeared:
                state.appInfo = client.appInfo()
                state.isReminderOn = client.isReminderEnabled()
                state.appearanceMode = client.appearanceMode()
                return .none

            case let .reminderToggled(isOn):
                state.isReminderOn = isOn
                return .run { [client] send in
                    await send(.reminderResponse(Result { try await client.setReminderEnabled(isOn) }))
                }

            case let .reminderResponse(result):
                state.isReminderOn = client.isReminderEnabled()
                if case let .failure(error) = result {
                    client.reportError(error)
                    state.alert = .notice(TextState("알림 설정을 변경하지 못했어요. 다시 시도해주세요."))
                }
                return .none

            case let .appearanceModeSelected(mode):
                state.appearanceMode = mode
                return .run { [client] _ in await client.setAppearanceMode(mode) }

            case let .menuTapped(menu):
                return .send(.delegate(.menuTapped(menu)))

            case .closeButtonTapped:
                return .send(.delegate(.close))

            case .alert, .delegate:
                return .none
            }
        }
        .ifLet(\.$alert, action: \.alert)
    }
}
