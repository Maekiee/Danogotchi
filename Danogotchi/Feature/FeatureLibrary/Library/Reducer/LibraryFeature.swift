import ComposableArchitecture
import Domain
import FeatureSupport
import Foundation
import OSLog
import Util

@Reducer
public struct LibraryFeature {
    @ObservableState
    public struct State: Equatable, Sendable {
        enum RemoteBooksStatus: Equatable { case idle, fetching }

        var books: [VocabBookStatus] = []
        var remoteBooks: [RemoteVocabBook]?
        var remoteBooksStatus = RemoteBooksStatus.idle
        @Presents var alert: AlertState<Never>?
    }

    public enum Action {
        case task
        case appeared
        case activeBookChanged
        case booksResponse(Result<[VocabBookStatus], Error>)
        case remoteBooksResponse(Result<[RemoteVocabBook], Error>)
        case bookButtonTapped(VocabBookKey)
        case closeButtonTapped
        case alert(PresentationAction<Never>)
        case delegate(Delegate)

        @CasePathable
        public enum Delegate: Equatable {
            case openBook(VocabBookKey)
            case close
        }
    }

    private enum CancelID {
        case reload
    }

    @Dependency(\.libraryClient) var client

    public var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .task:
                return .run { [client] send in
                    for await _ in client.activeBookChanges() {
                        await send(.activeBookChanged)
                    }
                }

            case .appeared:
                guard state.remoteBooks == nil, state.remoteBooksStatus == .idle else { return reload(state) }
                state.remoteBooksStatus = .fetching
                return .merge(reload(state), .run { [client] send in
                    await send(.remoteBooksResponse(Result { try await client.fetchRemoteBooks() }))
                })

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
                state.remoteBooksStatus = .idle
                state.remoteBooks = books
                return reload(state)

            case let .remoteBooksResponse(.failure(error)):
                state.remoteBooksStatus = .idle
                AppLogger.network.failure("서버 단어장 목록 조회 실패", error)
                client.reportError(error)
                return .none

            case let .bookButtonTapped(key):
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
