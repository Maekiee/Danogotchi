import ComposableArchitecture
import CoreGraphics
@testable import Danogotchi
import Foundation
import Testing

/// 모든 클라이언트에 live 값이 들어가는지 — 빠지면 unimplemented 이슈로 실패한다
@Suite(.tags(.integration))
@MainActor
final class LiveClientsTests {
    @Test func everyClientHasLiveValue() async {
        // 시작 준비가 디스크 저장소를 열지 않게 첫 단계에서 실패시킨다
        let app = AppDIContainer(
            databasePreparer: FailingDatabasePreparer(error: CocoaError(.fileReadUnknown)),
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

            // 저장소를 열지 않아 조회 자체는 실패할 수 있다 — 연결 여부만 본다
            _ = try? await calendar.fetch()
            _ = try? await studyStats.fetch()
            _ = try? await quiz.startQuiz()
            _ = try? library.fetchBooks([])
            _ = try? bookDetail.isActive(travelA1)
            _ = try? addVocab.update(UUID(), "", "", .noun)
            // 빈 주소라 내려받기 전에 실패한다
            _ = try? await searchTheme.save("")
            // 빈 데이터라 합성에서 실패한다
            _ = try? await photoTheme.save(Data(), #require(PhotoThemeCrop(CGRect(x: 0, y: 0, width: 1, height: 1))))
            _ = try? onboarding.isComplete()
            _ = setting.isReminderEnabled()
            _ = try? pet.fetchInfo()
            _ = try? await exploreVocab.fetchActive()
            _ = try? appClient.start()
            // 화면 크기는 클라이언트를 넣은 뒤에 정해진다
            app.screenSize.pixels = CGSize(width: 1179, height: 2556)
            #expect(photoTheme.previewPixelSize() == 2556)
        }
    }
}
