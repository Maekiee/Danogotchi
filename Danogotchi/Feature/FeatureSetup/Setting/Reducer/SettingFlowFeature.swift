import ComposableArchitecture
import Domain
import FeatureSupport
import Foundation

/// 설정 → 배경 테마 검색 → 내 사진 테마, 문의 메일과 개인정보 처리방침
@Reducer
public struct SettingFlowFeature {
    static let appStoreURL = URL(string: "itms-apps://itunes.apple.com/app/6753820016")
    static let privacyPolicyURL = URL(
        string: "https://nebulous-coffee-e6d.notion.site/27ef47543db2800eb0d0d6e910c09cfc?source=copy_link"
    )

    @Reducer
    public enum Path {
        case searchTheme(SearchThemeFeature)
        case photoTheme(PhotoThemeFeature)
    }

    @ObservableState
    public struct State: Equatable, Sendable {
        var setting = SettingFeature.State()
        var path = StackState<Path.State>()
        var inquiryInfo: AppInfo?
        var isMailSent = false
        var isPrivacyPolicyPresented = false
        @Presents var alert: AlertState<Never>?

        public init() {}
    }

    public enum Action: BindableAction {
        case setting(SettingFeature.Action)
        case path(StackActionOf<Path>)
        case binding(BindingAction<State>)
        case inquiryResponse(AppInfo?)
        case mailFinished(Result<Bool, Error>)
        case mailDismissed
        case alert(PresentationAction<Never>)
        case delegate(Delegate)

        @CasePathable
        public enum Delegate: Equatable {
            case close
        }
    }

    @Dependency(\.settingClient) var client
    @Dependency(\.openURL) var openURL

    public init() {}

    public var body: some ReducerOf<Self> {
        BindingReducer()
        Scope(\.setting, action: \.setting) { SettingFeature() }
        Reduce { state, action in
            switch action {
            case .setting(.delegate(.close)):
                return .send(.delegate(.close))

            case let .setting(.delegate(.menuTapped(menu))):
                return open(menu, state: &state)

            case let .inquiryResponse(info):
                state.inquiryInfo = info
                if info == nil {
                    state.alert = .notice(
                        title: TextState("메일 전송 실패"),
                        TextState("기기에 메일 계정이 설정되어 있지 않습니다. 아이폰 '설정' 앱에서 메일 계정을 추가해주세요.")
                    )
                }
                return .none

            case let .mailFinished(result):
                state.inquiryInfo = nil
                switch result {
                case let .success(isSent): state.isMailSent = isSent
                case let .failure(error): client.reportError(error)
                }
                return .none

            case .mailDismissed:
                guard state.isMailSent else { return .none }
                state.isMailSent = false
                state.alert = .notice(title: TextState("메일 전송 성공"), TextState("메일이 성공적으로 전송 되었습니다."))
                return .none

            case let .path(.element(id, .searchTheme(.delegate(.themeSaved)))):
                state.path.pop(from: id)
                return .none

            case .path(.element(_, .searchTheme(.delegate(.myPhotoTapped)))):
                state.path.append(.photoTheme(PhotoThemeFeature.State()))
                return .none

            case .path(.element(_, .photoTheme(.delegate(.themeSaved)))):
                state.path.removeAll()
                return .none

            case .setting, .path, .binding, .alert, .delegate:
                return .none
            }
        }
        .forEach(\.path, action: \.path)
        .ifLet(\.$alert, action: \.alert)
    }

    private func open(_ menu: SettingMenu.Action, state: inout State) -> Effect<Action> {
        switch menu {
        case .searchTheme:
            state.path.append(.searchTheme(SearchThemeFeature.State(mode: .settings)))
            return .none

        case .inquiry:
            return .run { [client] send in
                await send(.inquiryResponse(client.canSendMail() ? client.appInfo() : nil))
            }

        case .appStore:
            guard let url = Self.appStoreURL else { return .none }
            return .run { [openURL] _ in await openURL(url) }

        case .privacyPolicy:
            state.isPrivacyPolicyPresented = true
            return .none

        case .studyReminder, .appearanceMode, .appVersion:
            return .none
        }
    }
}

extension SettingFlowFeature.Path.State: Equatable, Sendable {}

extension SettingFlowFeature.State {
    public var visibleScreen: VisibleScreen {
        switch path.last {
        case .searchTheme: VisibleScreen(name: "SearchThemeViewController")
        case .photoTheme: VisibleScreen(name: "PhotoThemeView")
        case nil: VisibleScreen(name: "SettingTabViewController")
        }
    }
}
