import ComposableArchitecture
import Foundation
import OSLog

@Reducer
struct LibraryFeature {
    @ObservableState
    struct State: Equatable {
        var books: [VocabBookCardInfo] = []
        var remoteBooks: [RemoteVocabBook]?
        var isFetchingRemoteBooks = false
        @Presents var alert: AlertState<Never>?
    }

    enum Action {
        case appeared
        case activeBookChanged
        case booksResponse(Result<[VocabBookCardInfo], Error>)
        case remoteBooksResponse(Result<[RemoteVocabBook], Error>)
        case bookTapped(VocabBookKey)
        case closeButtonTapped
        case alert(PresentationAction<Never>)
        case delegate(Delegate)

        @CasePathable
        enum Delegate: Equatable {
            case openBook(VocabBookKey)
            case close
        }
    }

    private enum CancelID {
        case activeBookChanges
        case reload
    }

    @Dependency(\.libraryClient) var client

    var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .appeared:
                let changes = client.activeBookChanges()
                var effects = [
                    reload(state),
                    .run { send in
                        for await _ in changes {
                            await send(.activeBookChanged)
                        }
                    }
                    .cancellable(id: CancelID.activeBookChanges, cancelInFlight: true)
                ]
                if state.remoteBooks == nil, !state.isFetchingRemoteBooks {
                    state.isFetchingRemoteBooks = true
                    effects.append(.run { [client] send in
                        await send(.remoteBooksResponse(Result { try await client.fetchRemoteBooks() }))
                    })
                }
                return .merge(effects)

            case .activeBookChanged:
                return reload(state)

            case let .booksResponse(.success(books)):
                state.books = books
                return .none

            case let .booksResponse(.failure(error)):
                client.reportError(error)
                state.alert = .notice(TextState("단어장을 불러오지 못했어요. 다시 시도해주세요."))
                return .none

            case let .remoteBooksResponse(.success(books)):
                state.isFetchingRemoteBooks = false
                state.remoteBooks = books
                return reload(state)

            case let .remoteBooksResponse(.failure(error)):
                state.isFetchingRemoteBooks = false
                AppLogger.network.error("서버 단어장 목록 조회 실패: \(String(describing: error), privacy: .public)")
                client.reportError(error)
                return .none

            case let .bookTapped(key):
                return .send(.delegate(.openBook(key)))

            case .closeButtonTapped:
                return .send(.delegate(.close))

            case .alert, .delegate:
                return .none
            }
        }
        .ifLet(\.$alert, action: \.alert)
    }

    private func reload(_ state: State) -> Effect<Action> {
        .run { [client, remoteBooks = state.remoteBooks ?? []] send in
            await send(.booksResponse(Result { try await client.fetchBooks(remoteBooks) }))
        }
        .cancellable(id: CancelID.reload, cancelInFlight: true)
    }
}
