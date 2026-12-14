import ComposableArchitecture
import Foundation

/// 설정 목록: 학습 알림, 화면 모드, 메뉴
@Reducer
struct SettingFeature {
    @ObservableState
    struct State: Equatable {
        var appVersion = ""
        var isReminderOn = false
        var appearanceMode = AppearanceMode.system
        @Presents var alert: AlertState<Never>?
    }

    enum Action: BindableAction {
        case appeared
        case binding(BindingAction<State>)
        case reminderResponse(isFailed: Bool)
        case menuTapped(SettingMenu.Action)
        case closeButtonTapped
        case alert(PresentationAction<Never>)
        case delegate(Delegate)

        @CasePathable
        enum Delegate: Equatable {
            case menuTapped(SettingMenu.Action)
            case close
        }
    }

    @Dependency(\.settingClient) var client

    var body: some ReducerOf<Self> {
        BindingReducer()
        Reduce { state, action in
            switch action {
            case .appeared:
                state.appVersion = client.appVersion()
                state.isReminderOn = client.isReminderEnabled()
                state.appearanceMode = client.appearanceMode()
                return .none

            case .binding(\.isReminderOn):
                return .run { [client, isOn = state.isReminderOn] send in
                    do {
                        try await client.setReminderEnabled(isOn)
                        await send(.reminderResponse(isFailed: false))
                    } catch {
                        await send(.reminderResponse(isFailed: true))
                    }
                }

            case let .reminderResponse(isFailed):
                // 스위치는 실제 저장값을 따른다
                state.isReminderOn = client.isReminderEnabled()
                if isFailed {
                    state.alert = .notice(TextState("알림 설정을 변경하지 못했어요. 다시 시도해주세요."))
                }
                return .none

            case .binding(\.appearanceMode):
                return .run { [client, mode = state.appearanceMode] _ in
                    await client.setAppearanceMode(mode)
                }

            case let .menuTapped(menu):
                return .send(.delegate(.menuTapped(menu)))

            case .closeButtonTapped:
                return .send(.delegate(.close))

            case .binding, .alert, .delegate:
                return .none
            }
        }
        .ifLet(\.$alert, action: \.alert)
    }
}
