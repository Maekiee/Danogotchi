import ComposableArchitecture
import FeatureLibrary
import FeatureQuiz
import FeatureSetup
import FeatureStudyStats
import FeatureSupport

/// 메인: 단어 둘러보기와 거기서 전체 화면으로 여는 흐름들
@Reducer
struct MainFeature {
    @Reducer
    enum Destination {
        case library(LibraryFlowFeature)
        case setting(SettingFlowFeature)
        case calendar(StudyStatsFlowFeature)
        case quiz(QuizFlowFeature)
        case pet(PetFeature)
    }

    @ObservableState
    struct State: Equatable {
        var explore = ExploreVocabFeature.State()
        @Presents var destination: Destination.State?
    }

    enum Action {
        case explore(ExploreVocabFeature.Action)
        case destination(PresentationAction<Destination.Action>)
    }

    var body: some ReducerOf<Self> {
        Scope(\.explore, action: \.explore) {
            ExploreVocabFeature()
        }
        Reduce { state, action in
            switch action {
            case .explore(.delegate) where state.destination != nil:
                return .none

            case let .explore(.delegate(.menuTapped(menu))):
                switch menu {
                case .library:
                    state.destination = .library(LibraryFlowFeature.State())
                case .setting:
                    state.destination = .setting(SettingFlowFeature.State())
                case .calendar:
                    state.destination = .calendar(StudyStatsFlowFeature.State())
                case .pet:
                    state.destination = .pet(PetFeature.State())
                }
                return .none

            case let .explore(.delegate(.quizStarted(quizData))):
                state.destination = .quiz(QuizFlowFeature.State(quizData: quizData))
                return .none

            case .destination(.presented(.library(.delegate(.close)))),
                 .destination(.presented(.setting(.delegate(.close)))),
                 .destination(.presented(.calendar(.delegate(.close)))),
                 .destination(.presented(.quiz(.delegate(.finished)))),
                 .destination(.presented(.pet(.delegate(.close)))):
                state.destination = nil
                return .send(.explore(.refresh))

            case .explore, .destination:
                return .none
            }
        }
        .ifLet(\.$destination, action: \.destination)
    }
}

extension MainFeature.Destination.State: Equatable {}

extension MainFeature.State {
    var visibleScreen: VisibleScreen {
        switch destination {
        case nil: VisibleScreen(name: "ExploreVocabViewController")
        case let .library(state): state.visibleScreen
        case let .setting(state): state.visibleScreen
        case let .calendar(state): state.visibleScreen
        case let .quiz(state): state.visibleScreen
        case .pet: VisibleScreen(name: "PetViewController")
        }
    }
}
