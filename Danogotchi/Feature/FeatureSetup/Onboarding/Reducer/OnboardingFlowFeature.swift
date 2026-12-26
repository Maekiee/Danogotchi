import ComposableArchitecture
import Domain
import FeatureSupport
import Foundation

/// 관심 주제 → 배경 테마 → 알 선택 → 펫 이름. 테마를 이미 골랐으면 알 선택에서 시작한다
@Reducer
public struct OnboardingFlowFeature {
    @Reducer
    public enum RootScreen {
        case interest(OnboardingInterestFeature)
        case eggSelection(EggSelectionFeature)
    }

    @Reducer
    public enum Path {
        case searchTheme(SearchThemeFeature)
        case eggSelection(EggSelectionFeature)
        case petName(OnboardingPetNameFeature)
    }

    @ObservableState
    public struct State: Equatable, Sendable {
        var root: RootScreen.State
        var path = StackState<Path.State>()
        @Presents var photoTheme: PhotoThemeFeature.State?
        @Presents var alert: AlertState<Action.Alert>?
        var isPhotoThemeSaved = false

        public init(hasSelectedTheme: Bool) {
            root = hasSelectedTheme
                ? .eggSelection(EggSelectionFeature.State())
                : .interest(OnboardingInterestFeature.State())
        }
    }

    public enum Action {
        case root(RootScreen.Action)
        case path(StackActionOf<Path>)
        case photoTheme(PresentationAction<PhotoThemeFeature.Action>)
        case photoThemeDismissed
        case progressResponse(Result<OnboardingProgress, Error>)
        case alert(PresentationAction<Alert>)
        case delegate(Delegate)

        public enum Alert: Equatable, Sendable {
            case retryButtonTapped
        }

        @CasePathable
        public enum Delegate: Equatable {
            case completed
        }
    }

    @Dependency(\.onboardingClient) var client
    @Dependency(\.continuousClock) var clock

    public init() {}

    public var body: some ReducerOf<Self> {
        Scope(\.root, action: \.root) {
            RootScreen.body
        }
        Reduce { state, action in
            switch action {
            case .root(.interest(.delegate(.finished))):
                state.path.append(.searchTheme(SearchThemeFeature.State(mode: .onboarding)))
                return .none

            case let .root(.eggSelection(.delegate(.selected(type)))),
                 let .path(.element(_, .eggSelection(.delegate(.selected(type))))):
                state.path.append(.petName(OnboardingPetNameFeature.State(petType: type)))
                return .none

            case .path(.element(_, .searchTheme(.delegate(.themeSaved)))):
                return checkProgress()

            case .path(.element(_, .searchTheme(.delegate(.myPhotoTapped)))):
                state.photoTheme = PhotoThemeFeature.State(showsCloseButton: true)
                return .none

            case .photoTheme(.presented(.delegate(.themeSaved))):
                state.photoTheme = nil
                state.isPhotoThemeSaved = true
                return .none

            case .photoTheme(.presented(.delegate(.close))):
                state.photoTheme = nil
                return .none

            case .photoThemeDismissed:
                guard state.isPhotoThemeSaved else { return .none }
                state.isPhotoThemeSaved = false
                return checkProgress()

            case .progressResponse(.success(.completed)), .path(.element(_, .petName(.delegate(.finished)))):
                return .send(.delegate(.completed))

            case .progressResponse(.success):
                state.path.append(.eggSelection(EggSelectionFeature.State()))
                return .none

            case let .progressResponse(.failure(error)):
                client.reportError(error)
                state.alert = .progressFailed
                return .none

            case .alert(.presented(.retryButtonTapped)):
                return checkProgress(after: .alertDismissal)

            case .root, .path, .photoTheme, .alert, .delegate:
                return .none
            }
        }
        .forEach(\.path, action: \.path)
        .ifLet(\.$photoTheme, action: \.photoTheme) {
            PhotoThemeFeature()
        }
        .ifLet(\.$alert, action: \.alert)
    }

    /// 테마를 저장한 뒤 펫까지 있으면 온보딩을 끝내고, 없으면 알 선택으로 간다
    private func checkProgress(after delay: Duration? = nil) -> Effect<Action> {
        .run { [client, clock] send in
            if let delay { try await clock.sleep(for: delay) }
            await send(.progressResponse(Result { try await client.fetchProgress() }))
        }
    }
}

extension OnboardingFlowFeature.RootScreen.State: Equatable, Sendable {}
extension OnboardingFlowFeature.Path.State: Equatable, Sendable {}

extension AlertState where Action == OnboardingFlowFeature.Action.Alert {
    fileprivate static var progressFailed: Self {
        Self {
            TextState("데이터 조회 실패")
        } actions: {
            ButtonState(action: .retryButtonTapped) { TextState("재시도") }
        } message: {
            TextState("데이터를 불러오지 못했어요. 다시 시도해주세요.")
        }
    }
}

extension OnboardingFlowFeature.State {
    public var visibleScreen: VisibleScreen {
        if photoTheme != nil { return VisibleScreen(name: "PhotoThemeView") }
        switch path.last {
        case .searchTheme: return VisibleScreen(name: "SearchThemeViewController")
        case .eggSelection: return VisibleScreen(name: "EggSelectionViewController")
        case .petName: return VisibleScreen(name: "OnboardingPetNameViewController")
        case nil: break
        }
        switch root {
        case .interest: return VisibleScreen(name: "OnboardingInterestViewController")
        case .eggSelection: return VisibleScreen(name: "EggSelectionViewController")
        }
    }
}
