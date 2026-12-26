import ComposableArchitecture
import Domain
import Foundation

@Reducer
struct StudyStatsWordListFeature {
    @ObservableState
    struct State: Equatable {
        let words: [VocabStats]
        var order = VocabStats.Order.lowAccuracy
        var part: PartOfSpeech?

        var sortedWords: [VocabStats] { words.sorted(by: order, part: part) }
    }

    enum Action: BindableAction {
        case binding(BindingAction<State>)
        case wordTapped(VocabStats)
        case closeButtonTapped
        case delegate(Delegate)

        @CasePathable
        enum Delegate: Equatable {
            case close
            case navigate(StudyStatsDestination)
        }
    }

    var body: some ReducerOf<Self> {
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
