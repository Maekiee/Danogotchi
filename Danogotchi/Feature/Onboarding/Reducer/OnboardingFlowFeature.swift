import ComposableArchitecture
import Foundation

/// 관심 주제 → 배경 테마 → 알 선택 → 펫 이름. 테마를 이미 골랐으면 알 선택에서 시작한다
@Reducer
struct OnboardingFlowFeature {
    @Reducer
    enum Root {
        case interest(OnboardingInterestFeature)
        case eggSelection(EggSelectionFeature)
    }

    @Reducer
    enum Path {
        case searchTheme(SearchThemeFeature)
        case eggSelection(EggSelectionFeature)
        case petName(OnboardingPetNameFeature)
    }

    @ObservableState
    struct State: Equatable {
        var root: Root.State
        var path = StackState<Path.State>()
        @Presents var photoTheme: PhotoThemeFeature.State?
        @Presents var alert: AlertState<Action.Alert>?
        /// 내 사진 테마를 저장하고 닫히는 중
        var isPhotoThemeSaved = false

        init(hasSelectedTheme: Bool) {
            root = hasSelectedTheme
                ? .eggSelection(EggSelectionFeature.State())
                : .interest(OnboardingInterestFeature.State())
        }
    }

    enum Action {
        case root(Root.Action)
        case path(StackActionOf<Path>)
        case photoTheme(PresentationAction<PhotoThemeFeature.Action>)
        case photoThemeDismissed
        case progressResponse(Result<Bool, Error>)
        case alert(PresentationAction<Alert>)
        case delegate(Delegate)

        enum Alert: Equatable {
            case retryTapped
        }

        @CasePathable
        enum Delegate: Equatable {
            case completed
        }
    }

    @Dependency(\.onboardingClient) var client

    var body: some ReducerOf<Self> {
        Scope(state: \.root, action: \.root) {
            Root.body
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
                // 화면이 닫힌 뒤에 다음 갈래로 간다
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

            case .progressResponse(.success(true)), .path(.element(_, .petName(.delegate(.finished)))):
                return .send(.delegate(.completed))

            case .progressResponse(.success(false)):
                state.path.append(.eggSelection(EggSelectionFeature.State()))
                return .none

            case let .progressResponse(.failure(error)):
                client.reportError(error)
                state.alert = AlertState {
                    TextState("데이터 조회 실패")
                } actions: {
                    ButtonState(action: .retryTapped) { TextState("재시도") }
                } message: {
                    TextState("데이터를 불러오지 못했어요. 다시 시도해주세요.")
                }
                return .none

            case .alert(.presented(.retryTapped)):
                return checkProgress()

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
    private func checkProgress() -> Effect<Action> {
        .run { [client] send in
            await send(.progressResponse(Result { try await client.isComplete() }))
        }
    }
}

extension OnboardingFlowFeature.Root.State: Equatable {}
extension OnboardingFlowFeature.Path.State: Equatable {}
