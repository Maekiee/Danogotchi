import ComposableArchitecture
@testable import FeatureLibrary
@testable import FeatureMain
@testable import FeatureStudyStats
@testable import FeatureSupport
import Testing

/// 화면 breadcrumb가 가장 위에 보이는 화면의 이름을 고르는지 본다
@MainActor
final class VisibleScreenTests {
    @Test func mainPicksTopmostScreenOfPresentedFlow() {
        var main = MainFeature.State()
        #expect(main.visibleScreen.name == "ExploreVocabViewController")

        var library = LibraryFlowFeature.State()
        main.destination = .library(library)
        #expect(main.visibleScreen.name == "LibraryViewController")
        library.path.append(.bookDetail(VocabBookDetailFeature.State(key: travelA1)))
        main.destination = .library(library)
        #expect(main.visibleScreen.name == "VocabBookDetailViewController")

        var stats = StudyStatsFlowFeature.State()
        stats.path.append(.stats(StudyStatsFeature.State()))
        main.destination = .calendar(stats)
        #expect(main.visibleScreen.name == "StudyStatsView")
    }

    @Test func appHasNoScreenWhilePreparing() {
        #expect(AppFeature.State().visibleScreen == nil)
    }
}
