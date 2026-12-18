import ComposableArchitecture
import Foundation
import OSLog

@Reducer
struct SearchThemeFeature {
    @ObservableState
    struct State: Equatable {
        let mode: SearchThemeEntryMode
        var searchText = ""
        var images: [ThemeImageViewData] = []
        var isEmptyResult = false
        var selectedThemeURL: String?
        var isSaving = false
        @Presents var alert: AlertState<Never>?

        /// 지금 목록의 검색어, 첫 조회 전과 처음 자동 검색이 실패한 뒤에는 nil
        var query: String?
        /// 마지막으로 제출한 입력, 같은 입력을 이어서 제출하면 다시 찾지 않는다. 실패하면 nil
        var submittedText: String?
        var nextPage = 1
        var totalCount = 0
        var isLoading = false
    }

    enum Action: BindableAction {
        case appeared
        case binding(BindingAction<State>)
        case searchSubmitted
        case endReached
        case searchResponse(page: Int, Result<SearchPhotoEntity, Error>)
        case imageTapped(ThemeImageViewData)
        case submitButtonTapped
        case saveResponse(Result<Void, Error>)
        case myPhotoButtonTapped
        case alert(PresentationAction<Never>)
        case delegate(Delegate)

        @CasePathable
        enum Delegate: Equatable {
            case themeSaved
            case myPhotoTapped
        }
    }

    private enum CancelID { case search }

    @Dependency(\.searchThemeClient) var client

    var body: some ReducerOf<Self> {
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
                // 실패 알림이 떠 있으면 요청하지 않아 실패가 저절로 되풀이되지 않는다
                guard !state.isLoading, state.alert == nil,
                      state.images.count < state.totalCount, let query = state.query else { return .none }
                return search(&state, query: query, page: state.nextPage)

            case let .searchResponse(page, .success(entity)):
                state.isLoading = false
                state.totalCount = entity.total
                state.nextPage = page + 1
                // 쪽이 겹쳐 같은 사진이 다시 오면 처음 것만 남긴다
                var ids = Set(state.images.map(\.id))
                state.images += entity.results.map(ThemeImageViewData.init(from:)).filter { ids.insert($0.id).inserted }
                state.isEmptyResult = state.images.isEmpty
                return .none

            case let .searchResponse(page, .failure(error)):
                state.isLoading = false
                state.isEmptyResult = false
                if page == 1 {
                    // 요청할 때 적은 기록을 지워 같은 검색을 다시 받는다
                    if state.submittedText == nil { state.query = nil }
                    state.submittedText = nil
                }
                // 에러에 든 실패 URL에는 검색어가 있어 허용된 정보만 남긴다
                let info = String(describing: CrashReporter.sanitized(error))
                AppLogger.network.error("테마 조회 실패(page=\(page)): \(info, privacy: .public)")
                return fail(&state, error)

            case let .imageTapped(image):
                state.selectedThemeURL = state.selectedThemeURL == image.themeImageUrl ? nil : image.themeImageUrl
                return .none

            case .submitButtonTapped:
                guard let rawURL = state.selectedThemeURL, !state.isSaving else { return .none }
                state.isSaving = true
                return .run { [client] send in
                    await send(.saveResponse(Result { try await client.save(rawURL) }))
                }

            case .saveResponse(.success):
                state.isSaving = false
                return .send(.delegate(.themeSaved))

            case let .saveResponse(.failure(error)):
                state.isSaving = false
                AppLogger.network.error("테마 이미지 저장 실패: \(String(describing: CrashReporter.sanitized(error)), privacy: .public)")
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
        state.isLoading = true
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
