import ComposableArchitecture
import Domain
import FeatureSupport
import Foundation

/// 캘린더 → 학습 통계 → 학습한 단어, 단어 상세 시트
@Reducer
public struct StudyStatsFlowFeature {
    @Reducer
    public enum Path {
        case stats(StudyStatsFeature)
        case words(StudyStatsWordListFeature)
    }

    /// 시트로 띄우는 단어 상세
    struct WordDetail: Equatable, Identifiable {
        let word: VocabStats
        let isDaily: Bool

        var id: UUID { word.id }
    }

    @ObservableState
    public struct State: Equatable, Sendable {
        var calendar = CalendarFeature.State()
        var path = StackState<Path.State>()
        var wordDetail: WordDetail?

        public init() {}
    }

    public enum Action: BindableAction {
        case calendar(CalendarFeature.Action)
        case path(StackActionOf<Path>)
        case binding(BindingAction<State>)
        case delegate(Delegate)

        @CasePathable
        public enum Delegate: Equatable {
            case close
        }
    }

    public init() {}

    public var body: some ReducerOf<Self> {
        BindingReducer()
        Scope(\.calendar, action: \.calendar) { CalendarFeature() }
        Reduce { state, action in
            switch action {
            case .calendar(.delegate(.close)),
                 .path(.element(_, .stats(.delegate(.close)))),
                 .path(.element(_, .words(.delegate(.close)))):
                return .send(.delegate(.close))

            case let .calendar(.delegate(.navigate(destination))),
                 let .path(.element(_, .stats(.delegate(.navigate(destination))))),
                 let .path(.element(_, .words(.delegate(.navigate(destination))))):
                let wasCalendarOnTop = state.path.isEmpty
                show(destination, in: &state)
                return wasCalendarOnTop && !state.path.isEmpty ? .send(.calendar(.disappeared)) : .none

            case .calendar, .path, .binding, .delegate:
                return .none
            }
        }
        .forEach(\.path, action: \.path)
    }

    /// 이미 띄운 화면은 다시 띄우지 않는다(연달아 누름)
    private func show(_ destination: StudyStatsDestination, in state: inout State) {
        guard state.wordDetail == nil else { return }
        switch destination {
        case .stats:
            guard state.path.isEmpty else { return }
            state.path.append(.stats(StudyStatsFeature.State()))

        case let .words(words):
            if case .words = state.path.last { return }
            state.path.append(.words(StudyStatsWordListFeature.State(words: words)))

        case let .word(word, isDaily):
            state.wordDetail = WordDetail(word: word, isDaily: isDaily)
        }
    }
}

extension StudyStatsFlowFeature.Path.State: Equatable, Sendable {}

extension StudyStatsFlowFeature.State {
    public var visibleScreen: VisibleScreen {
        if let wordDetail {
            return VisibleScreen(name: wordDetail.isDaily ? "CalendarWordDetailView" : "StudyStatsWordDetailView")
        }
        switch path.last {
        case .stats: return VisibleScreen(name: "StudyStatsView")
        case .words: return VisibleScreen(name: "StudyStatsWordListView")
        case nil: return VisibleScreen(name: "CalendarView")
        }
    }
}
