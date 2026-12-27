import ComposableArchitecture
import Domain
import FeatureSupport
import Foundation
import OSLog
import Util

@Reducer
public struct SearchThemeFeature {
    @ObservableState
    public struct State: Equatable, Sendable {
        enum LoadStatus: Equatable { case idle, loading }
        enum SaveStatus: Equatable { case idle, saving }

        let mode: SearchThemeEntryMode
        var searchText = ""
        var images: [ThemePhoto] = []
        var isEmptyResult = false
        var selectedThemeURL: String?
        var saveStatus = SaveStatus.idle
        @Presents var alert: AlertState<Never>?

        var query: String?
        var submittedText: String?
        var nextPage = 1
        var totalCount = 0
        var loadStatus = LoadStatus.idle

        var submitTitle: String {
            mode == .onboarding ? String(localized: "시작하기") : String(localized: "수정하기")
        }
    }

    public enum Action: BindableAction {
        case appeared
        case binding(BindingAction<State>)
        case searchSubmitted
        case endReached
        case searchResponse(page: Int, Result<ThemePhotoPage, Error>)
        case imageTapped(ThemePhoto)
        case submitButtonTapped
        case saveResponse(Result<Void, Error>)
        case myPhotoButtonTapped
        case alert(PresentationAction<Never>)
        case delegate(Delegate)

        @CasePathable
        public enum Delegate: Equatable {
            case themeSaved
            case myPhotoTapped
        }
    }

    private enum CancelID { case search }

    @Dependency(\.searchThemeClient) var client

    public var body: some ReducerOf<Self> {
        BindingReducer()
        Reduce { state, action in
            switch action {
            case .appeared:
                guard state.query == nil else { return .none }
                return search(&state, query: "library", page: 1)

            case .searchSubmitted:
                guard state.submittedText != state.searchText else { return .none }
                state.submittedText = state.searchText
                return search(&state, query: state.searchText, page: 1)

            case .endReached:
                guard state.loadStatus == .idle, state.alert == nil,
                      state.images.count < state.totalCount, let query = state.query else { return .none }
                return search(&state, query: query, page: state.nextPage)

            case let .searchResponse(page, .success(result)):
                state.loadStatus = .idle
                state.totalCount = result.total
                state.nextPage = page + 1
                var ids = Set(state.images.map(\.id))
                state.images += result.photos.filter { ids.insert($0.id).inserted }
                state.isEmptyResult = state.images.isEmpty
                return .none

            case let .searchResponse(page, .failure(error)):
                state.loadStatus = .idle
                state.isEmptyResult = false
                if page == 1 {
                    if state.submittedText == nil { state.query = nil }
                    state.submittedText = nil
                }
                AppLogger.network.failure("테마 조회 실패(page=\(page))", error)
                return fail(&state, error)

            case let .imageTapped(photo):
                state.selectedThemeURL = state.selectedThemeURL == photo.rawURL ? nil : photo.rawURL
                return .none

            case .submitButtonTapped:
                guard let rawURL = state.selectedThemeURL, state.saveStatus == .idle else { return .none }
                state.saveStatus = .saving
                return .run { [client] send in
                    await send(.saveResponse(Result { try await client.save(rawURL) }))
                }

            case .saveResponse(.success):
                state.saveStatus = .idle
                return .send(.delegate(.themeSaved))

            case let .saveResponse(.failure(error)):
                state.saveStatus = .idle
                AppLogger.network.failure("테마 이미지 저장 실패", error)
                return fail(&state, error)

            case .myPhotoButtonTapped:
                return .send(.delegate(.myPhotoTapped))

            case .binding, .alert, .delegate:
                return .none
            }
        }
        .ifLet(\.$alert, action: \.alert)
    }

    /// 첫 쪽이면 목록을 비우고 찾는다. 진행 중인 조회는 취소되고 그 응답은 버려진다
    private func search(_ state: inout State, query: String, page: Int) -> Effect<Action> {
        state.loadStatus = .loading
        if page == 1 {
            state.query = query
            state.nextPage = 1
            state.totalCount = 0
            state.images = []
            state.isEmptyResult = false
        }
        return .run { [client] send in
            await send(.searchResponse(page: page, Result { try await client.search(query, page) }))
        }
        .cancellable(id: CancelID.search, cancelInFlight: true)
    }

    private func fail(_ state: inout State, _ error: Error) -> Effect<Action> {
        client.reportError(error)
        state.alert = .notice(TextState("잠시후 다시 시도해주세요"))
        return .none
    }
}
