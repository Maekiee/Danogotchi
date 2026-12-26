import ComposableArchitecture
import FeatureSupport

/// 단어장 목록 → 단어장 상세 → 단어 추가·수정
@Reducer
public struct LibraryFlowFeature {
    @Reducer
    public enum Path {
        case bookDetail(VocabBookDetailFeature)
        case addVocab(AddVocabFeature)
    }

    @ObservableState
    public struct State: Equatable, Sendable {
        var library = LibraryFeature.State()
        var path = StackState<Path.State>()

        public init() {}
    }

    public enum Action {
        case library(LibraryFeature.Action)
        case path(StackActionOf<Path>)
        case delegate(Delegate)

        @CasePathable
        public enum Delegate: Equatable {
            case close
        }
    }

    public init() {}

    public var body: some ReducerOf<Self> {
        Scope(\.library, action: \.library) { LibraryFeature() }
        Reduce { state, action in
            switch action {
            case .library(.delegate(.close)):
                return .send(.delegate(.close))

            case let .library(.delegate(.openBook(key))):
                state.path.append(.bookDetail(VocabBookDetailFeature.State(key: key)))
                return .none

            case .path(.element(_, .bookDetail(.delegate(.addTapped)))):
                state.path.append(.addVocab(AddVocabFeature.State()))
                return .none

            case let .path(.element(_, .bookDetail(.delegate(.editTapped(vocab))))):
                state.path.append(.addVocab(AddVocabFeature.State(editing: vocab)))
                return .none

            case let .path(.element(id, .addVocab(.delegate(.editCompleted)))):
                state.path.pop(from: id)
                if let detailID = state.path.ids.last {
                    state.path[id: detailID, case: \.bookDetail]?.showEditCompleted()
                }
                return .none

            case .library, .path, .delegate:
                return .none
            }
        }
        .forEach(\.path, action: \.path)
    }
}

extension LibraryFlowFeature.Path.State: Equatable, Sendable {}

extension LibraryFlowFeature.State {
    public var visibleScreen: VisibleScreen {
        switch path.last {
        case .bookDetail: VisibleScreen(name: "VocabBookDetailViewController")
        case .addVocab: VisibleScreen(name: "AddVocabViewController")
        case nil: VisibleScreen(name: "LibraryViewController")
        }
    }
}
