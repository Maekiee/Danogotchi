import ComposableArchitecture
import Domain
import FeatureSupport
import Foundation

@Reducer
public struct VocabBookDetailFeature {
    @ObservableState
    public struct State: Equatable, Sendable {
        enum LoadStatus: Equatable { case idle, loading }
        enum ActiveChangeStatus: Equatable { case idle, waitingForWords(Bool), changing }

        let key: VocabBookKey
        var words: [LearningVocab] = []
        var isActive = false
        var isDownloaded = false
        var loadStatus = LoadStatus.idle
        var activeChangeStatus = ActiveChangeStatus.idle
        var toast: String?
        @Presents var alert: AlertState<Never>?
        @Presents var menu: ConfirmationDialogState<Action.Menu>?
        var menuVocabID: Vocab.ID?

        var isMyBook: Bool { key.topic == .myBook }
        var showsSpinner: Bool { loadStatus == .loading && words.isEmpty }
        var learningButtonTitle: String { isActive ? String(localized: "학습중") : String(localized: "학습하기") }

        mutating func showEditCompleted() {
            toast = String(localized: "단어가 수정 되었습니다.")
        }
    }

    public enum Action {
        case appeared
        case wordsResponse(Result<[LearningVocab], Error>)
        case activeResponse(Result<Bool?, Error>)
        case startLearningButtonTapped
        case setActiveResponse(Result<Bool, Error>)
        case saveButtonTapped(Vocab)
        case saveResponse(Vocab.ID, Result<Bool, Error>)
        case moreButtonTapped(Vocab)
        case menu(PresentationAction<Menu>)
        case deleteResponse(Vocab.ID, Result<Void, Error>)
        case addButtonTapped
        case toastDismissed
        case alert(PresentationAction<Never>)
        case delegate(Delegate)

        public enum Menu: Equatable, Sendable {
            case editButtonTapped(Vocab)
            case deleteButtonTapped(Vocab)
        }

        @CasePathable
        public enum Delegate: Equatable {
            case addTapped
            case editTapped(Vocab)
        }
    }

    private enum CancelID { case load }

    @Dependency(\.vocabBookDetailClient) var client

    public var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .appeared:
                state.loadStatus = .loading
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
                state.loadStatus = .idle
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

            case .startLearningButtonTapped:
                guard state.activeChangeStatus == .idle else { return .none }
                guard state.loadStatus == .idle || state.isDownloaded else {
                    state.activeChangeStatus = .waitingForWords(!state.isActive)
                    return .none
                }
                return setActive(!state.isActive, &state)

            case let .setActiveResponse(result):
                state.activeChangeStatus = .idle
                switch result {
                case let .success(isActive):
                    state.isActive = isActive
                case let .failure(error):
                    client.reportError(error)
                    state.alert = .activeChangeFailure
                }
                return .none

            case let .saveButtonTapped(vocab):
                return .run { [client] send in
                    await send(.saveResponse(vocab.id, Result { try await client.toggleSave(vocab) }))
                }

            case let .saveResponse(id, .success(isSaved)):
                guard let index = state.words.firstIndex(where: { $0.word.id == id }) else { return .none }
                state.words[index].isSaved = isSaved
                return .none

            case let .saveResponse(_, .failure(error)):
                client.reportError(error)
                state.alert = .notice(TextState("저장하지 못했어요. 다시 시도해주세요."))
                return .none

            case let .moreButtonTapped(vocab):
                guard state.loadStatus == .idle else { return .none }
                state.menu = .wordMenu(for: vocab)
                state.menuVocabID = vocab.id
                return .none

            case let .menu(.presented(.editButtonTapped(vocab))):
                return .send(.delegate(.editTapped(vocab)))

            case let .menu(.presented(.deleteButtonTapped(vocab))):
                return .run { [client] send in
                    await send(.deleteResponse(vocab.id, Result { try await client.delete(vocab) }))
                }

            case let .deleteResponse(id, .success):
                state.words.removeAll { $0.word.id == id }
                return .none

            case let .deleteResponse(_, .failure(error)):
                client.reportError(error)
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

    /// 단어를 기다리느라 미뤄 둔 학습중 값이 있으면 적용
    private func applyPendingActive(_ state: inout State) -> Effect<Action> {
        guard case let .waitingForWords(isActive) = state.activeChangeStatus else { return .none }
        return setActive(isActive, &state)
    }

    private func setActive(_ isActive: Bool, _ state: inout State) -> Effect<Action> {
        state.activeChangeStatus = .changing
        return .run { [client, key = state.key, loaded = state.words.map(\.word)] send in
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
            if vocab.isEditable {
                ButtonState(action: .editButtonTapped(vocab)) { TextState("수정하기") }
            }
            ButtonState(role: .destructive, action: .deleteButtonTapped(vocab)) { TextState("지우기") }
            ButtonState(role: .cancel) { TextState("취소") }
        }
    }
}
