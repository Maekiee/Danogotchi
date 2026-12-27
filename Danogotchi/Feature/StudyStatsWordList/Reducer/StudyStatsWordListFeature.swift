import ComposableArchitecture
import Domain
import Foundation

@Reducer
public struct StudyStatsWordListFeature {
    @ObservableState
    public struct State: Equatable, Sendable {
        let words: [VocabStats]
        var order = VocabStats.Order.lowAccuracy
        var part: PartOfSpeech?

        var sortedWords: [VocabStats] { words.sorted(by: order, part: part) }
    }

    public enum Action: BindableAction {
        case binding(BindingAction<State>)
        case wordTapped(VocabStats)
        case closeButtonTapped
        case delegate(Delegate)

        @CasePathable
        public enum Delegate: Equatable {
            case close
            case navigate(StudyStatsDestination)
        }
    }

    public var body: some ReducerOf<Self> {
        BindingReducer()
        Reduce { _, action in
            switch action {
            case let .wordTapped(word):
                .send(.delegate(.navigate(.word(word, isDaily: false))))

            case .closeButtonTapped:
                .send(.delegate(.close))

            case .binding, .delegate:
                .none
            }
        }
    }
}
