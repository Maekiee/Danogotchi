import ComposableArchitecture
import CoreGraphics
@testable import Danogotchi
@testable import Domain
@testable import DomainTesting
@testable import FeatureLibrary
@testable import FeatureMain
@testable import FeatureQuiz
@testable import FeatureSetup
@testable import FeatureStudyStats
import Foundation
import Testing

/// 모든 클라이언트에 live 값이 들어가는지 — 빠지면 unimplemented 이슈로 실패한다
@Suite(.tags(.integration))
@MainActor
final class LiveClientsTests {
    @Test func everyClientHasLiveValue() async {
        let app = AppDIContainer(
            databasePreparer: MockDatabasePreparing(prepareIfNeededHandler: { throw CocoaError(.fileReadUnknown) }),
            reportError: { _ in }
        )

        await withDependencies {
            app.installLiveClients(into: &$0)
        } operation: {
            @Dependency(\.calendarClient) var calendar
            @Dependency(\.studyStatsClient) var studyStats
            @Dependency(\.photoThemeClient) var photoTheme
            @Dependency(\.quizClient) var quiz
            @Dependency(\.libraryClient) var library
            @Dependency(\.vocabBookDetailClient) var bookDetail
            @Dependency(\.addVocabClient) var addVocab
            @Dependency(\.searchThemeClient) var searchTheme
            @Dependency(\.onboardingClient) var onboarding
            @Dependency(\.settingClient) var setting
            @Dependency(\.petClient) var pet
            @Dependency(\.exploreVocabClient) var exploreVocab
            @Dependency(\.appClient) var appClient

            _ = try? await calendar.fetch()
            _ = try? await studyStats.fetch()
            _ = try? await quiz.startQuiz()
            _ = try? library.fetchBooks([])
            _ = try? bookDetail.isActive(travelA1)
            _ = try? addVocab.update(UUID(), "", "", .noun)
            _ = try? await searchTheme.save("")
            _ = try? await photoTheme.save(Data(), #require(PhotoThemeCrop(CGRect(x: 0, y: 0, width: 1, height: 1))))
            _ = try? onboarding.fetchProgress()
            _ = setting.isReminderEnabled()
            _ = try? pet.fetchInfo()
            _ = try? await exploreVocab.fetchActive()
            _ = try? appClient.prepareDatabase()
            app.screenSize.pixels = CGSize(width: 1179, height: 2556)
            #expect(photoTheme.previewPixelSize() == 2556)
        }
    }
}
