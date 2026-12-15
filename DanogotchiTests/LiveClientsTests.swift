import ComposableArchitecture
@testable import Danogotchi
import Foundation
import Testing
import UIKit

/// 모든 클라이언트에 live 값이 들어가는지 — 빠지면 unimplemented 이슈로 실패한다
@Suite(.tags(.integration))
@MainActor
final class LiveClientsTests {
    @Test func everyClientHasLiveValue() async {
        // 시작 준비가 디스크 저장소를 열지 않게 첫 단계에서 실패시킨다
        let app = AppDIContainer(
            screenPixelSize: CGSize(width: 1179, height: 2556),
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
            _ = try? await library.fetchBooks([])
            _ = try? await bookDetail.isActive(travelA1)
            _ = try? await addVocab.update(UUID(), "", "", .noun)
            // 빈 주소라 내려받기 전에 실패한다
            _ = try? await searchTheme.save("")
            _ = try? await onboarding.isComplete()
            _ = setting.isReminderEnabled()
            _ = try? await pet.fetchInfo()
            _ = try? await exploreVocab.fetchActive()
            _ = try? appClient.start()
            #expect(photoTheme.previewPixelSize == 2556)
        }
    }
}
