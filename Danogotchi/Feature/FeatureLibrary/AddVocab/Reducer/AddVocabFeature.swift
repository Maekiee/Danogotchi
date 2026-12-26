import ComposableArchitecture
import Domain
import FeatureSupport
import Foundation

/// 단어 추가, `editing`이 있으면 그 단어 수정
@Reducer
public struct AddVocabFeature {
    @ObservableState
    public struct State: Equatable, Sendable {
        enum SaveStatus: Equatable { case idle, saving }

        let editingVocab: Vocab?
        var word: String
        var meaning: String
        var partOfSpeech: PartOfSpeech
        var toast: String?
        var saveStatus = SaveStatus.idle
        @Presents var alert: AlertState<Never>?

        /// 품사 정보가 없는 단어는 첫 품사로 시작한다
        init(editing vocab: Vocab? = nil) {
            editingVocab = vocab
            word = vocab?.word ?? ""
            meaning = vocab?.meaning ?? ""
            partOfSpeech = vocab?.partOfSpeech ?? PartOfSpeech.allCases[0]
        }

        var isEditing: Bool { editingVocab != nil }
        var title: String { isEditing ? "Edit a word" : "Add a word" }
        var saveButtonTitle: String { isEditing ? String(localized: "수정") : String(localized: "저장") }
        var canSave: Bool { saveStatus == .idle && !trimmedWord.isEmpty && !trimmedMeaning.isEmpty }
        fileprivate var trimmedWord: String { word.trimmingCharacters(in: .whitespacesAndNewlines) }
        fileprivate var trimmedMeaning: String { meaning.trimmingCharacters(in: .whitespacesAndNewlines) }
    }

    public enum Action: BindableAction {
        case binding(BindingAction<State>)
        case saveButtonTapped
        case saveResponse(Result<Void, Error>)
        case toastDismissed
        case alert(PresentationAction<Never>)
        case delegate(Delegate)

        @CasePathable
        public enum Delegate: Equatable {
            case editCompleted
        }
    }

    @Dependency(\.addVocabClient) var client

    public var body: some ReducerOf<Self> {
        BindingReducer()
        Reduce { state, action in
            switch action {
            case .saveButtonTapped:
                guard state.canSave else { return .none }
                state.saveStatus = .saving
                return .run { [client, id = state.editingVocab?.id, word = state.trimmedWord,
                               meaning = state.trimmedMeaning, partOfSpeech = state.partOfSpeech] send in
                        await send(.saveResponse(Result {
                            if let id {
                                try await client.update(id, word, meaning, partOfSpeech)
                            } else {
                                try await client.add(word, meaning, partOfSpeech)
                            }
                        }))
                }

            case .saveResponse(.success):
                state.saveStatus = .idle
                guard !state.isEditing else { return .send(.delegate(.editCompleted)) }
                state.word = ""
                state.meaning = ""
                state.partOfSpeech = PartOfSpeech.allCases[0]
                state.toast = String(localized: "단어가 추가 되었습니다.")
                return .none

            case let .saveResponse(.failure(error)):
                state.saveStatus = .idle
                client.reportError(error)
                state.alert = .notice(TextState("저장하지 못했어요. 다시 시도해주세요."))
                return .none

            case .toastDismissed:
                state.toast = nil
                return .none

            case .binding, .alert, .delegate:
                return .none
            }
        }
        .ifLet(\.$alert, action: \.alert)
    }
}
