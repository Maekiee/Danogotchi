import ComposableArchitecture
import Foundation

@Reducer
struct VocabBookDetailFeature {
    @ObservableState
    struct State: Equatable {
        let key: VocabBookKey
        var words: [VocabDisplayInfo] = []
        var isActive = false
        /// 받은 단어장은 단어 읽기를 기다리지 않고 학습중을 바꾼다
        var isDownloaded = false
        var isLoadingWords = false
        /// 학습중 켜기·끄기를 처리하는 중
        var isChangingActive = false
        /// 단어 읽기가 끝난 뒤 적용할 학습중 값
        var pendingActive: Bool?
        var toast: String?
        @Presents var alert: AlertState<Never>?
        @Presents var menu: ConfirmationDialogState<Action.Menu>?
        /// 메뉴를 연 단어, 그 카드에서 메뉴가 뜬다
        var menuVocabID: Vocab.ID?

        var isMyBook: Bool { key.topic == .myBook }
    }

    enum Action {
        case appeared
        case wordsResponse(Result<[VocabDisplayInfo], Error>)
        case activeResponse(Result<Bool?, Error>)
        case startLearningTapped
        case setActiveResponse(Result<Bool, Error>)
        case saveTapped(Vocab)
        case saveResponse(Vocab.ID, Result<Bool, Error>)
        case moreTapped(Vocab)
        case menu(PresentationAction<Menu>)
        case deleteResponse(Vocab.ID, Result<Void, Error>)
        case addButtonTapped
        case toastDismissed
        case alert(PresentationAction<Never>)
        case delegate(Delegate)

        enum Menu: Equatable {
            case editTapped(Vocab)
            case deleteTapped(Vocab)
        }

        @CasePathable
        enum Delegate: Equatable {
            case addTapped
            case editTapped(Vocab)
        }
    }

    private enum CancelID { case load }

    @Dependency(\.vocabBookDetailClient) var client

    var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .appeared:
                state.isLoadingWords = true
                return .merge(
                    .run { [client, key = state.key, loaded = state.words.map(\.word)] send in
                        await send(.wordsResponse(Result { try await client.fetchWords(key, loaded) }))
                    }
                    .cancellable(id: CancelID.load, cancelInFlight: true),
                    .run { [client, key = state.key] send in
                        await send(.activeResponse(Result { try await client.isActive(key) }))
                    }
                )

            case let .wordsResponse(result):
                state.isLoadingWords = false
                switch result {
                case let .success(words):
                    state.words = words
                case let .failure(error):
                    client.reportError(error)
                    state.alert = .notice(TextState("단어를 불러오지 못했어요. 다시 시도해주세요."))
                }
                return applyPendingActive(&state)

            case let .activeResponse(.success(isActive)):
                state.isActive = isActive ?? false
                state.isDownloaded = isActive != nil
                return state.isDownloaded ? applyPendingActive(&state) : .none

            case let .activeResponse(.failure(error)):
                client.reportError(error)
                state.alert = .activeChangeFailure
                return .none

            case .startLearningTapped:
                guard !state.isChangingActive else { return .none }
                state.isChangingActive = true
                // 읽는 중인 단어를 기다려 서버를 다시 읽지 않는다
                guard !state.isLoadingWords || state.isDownloaded else {
                    state.pendingActive = !state.isActive
                    return .none
                }
                return setActive(!state.isActive, state)

            case let .setActiveResponse(result):
                state.isChangingActive = false
                switch result {
                case let .success(isActive): state.isActive = isActive
                case .failure: state.alert = .activeChangeFailure
                }
                return .none

            case let .saveTapped(vocab):
                return .run { [client] send in
                    await send(.saveResponse(vocab.id, Result { try await client.toggleSave(vocab) }))
                }

            case let .saveResponse(id, .success(isSaved)):
                guard let index = state.words.firstIndex(where: { $0.word.id == id }) else { return .none }
                state.words[index].isSaved = isSaved
                return .none

            case .saveResponse(_, .failure):
                state.alert = .notice(TextState("저장하지 못했어요. 다시 시도해주세요."))
                return .none

            case let .moreTapped(vocab):
                // 다시 읽는 동안 보이는 옛 단어로 수정 폼을 열지 않는다
                guard !state.isLoadingWords else { return .none }
                state.menu = .wordMenu(for: vocab)
                state.menuVocabID = vocab.id
                return .none

            case let .menu(.presented(.editTapped(vocab))):
                return .send(.delegate(.editTapped(vocab)))

            case let .menu(.presented(.deleteTapped(vocab))):
                return .run { [client] send in
                    await send(.deleteResponse(vocab.id, Result { try await client.delete(vocab) }))
                }

            case let .deleteResponse(id, .success):
                state.words.removeAll { $0.word.id == id }
                return .none

            case .deleteResponse(_, .failure):
                state.alert = .notice(TextState("삭제하지 못했어요. 다시 시도해주세요."))
                return .none

            case .addButtonTapped:
                return .send(.delegate(.addTapped))

            case .toastDismissed:
                state.toast = nil
                return .none

            case .alert, .menu, .delegate:
                return .none
            }
        }
        .ifLet(\.$alert, action: \.alert)
        .ifLet(\.$menu, action: \.menu)
    }

    /// 미뤄 둔 학습중 값이 있으면 적용
    private func applyPendingActive(_ state: inout State) -> Effect<Action> {
        guard let isActive = state.pendingActive else { return .none }
        state.pendingActive = nil
        return setActive(isActive, state)
    }

    private func setActive(_ isActive: Bool, _ state: State) -> Effect<Action> {
        .run { [client, key = state.key, loaded = state.words.map(\.word)] send in
            await send(.setActiveResponse(Result {
                try await client.setActive(key, isActive, loaded)
                return isActive
            }))
        }
    }
}

extension AlertState where Action == Never {
    fileprivate static var activeChangeFailure: Self {
        .notice(TextState("단어장 상태를 변경하거나 불러오지 못했어요. 다시 시도해주세요."))
    }
}

extension ConfirmationDialogState where Action == VocabBookDetailFeature.Action.Menu {
    /// 서버에서 받은 단어를 저장한 것(sourceWordId 있음)은 수정할 수 없다
    static func wordMenu(for vocab: Vocab) -> Self {
        Self(titleVisibility: .visible) {
            TextState(verbatim: vocab.word)
        } actions: {
            if vocab.sourceWordId == nil {
                ButtonState(action: .editTapped(vocab)) { TextState("수정하기") }
            }
            ButtonState(role: .destructive, action: .deleteTapped(vocab)) { TextState("지우기") }
            ButtonState(role: .cancel) { TextState("취소") }
        }
    }
}
