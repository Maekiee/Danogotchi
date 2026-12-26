import ConcurrencyExtras
@testable import Domain
@testable import DomainTesting
import Foundation
import Testing

@MainActor
final class AppearanceModeUseCaseTests {
    private let settings = FakeUserSettingsRepository()
    private let applier = MockAppearanceApplying(applyHandler: { _ in })

    @Test func setSavesAppliesAndTracksMode() {
        let analytics = MockAnalyticsTracking(trackHandler: { _ in })
        let useCase = DefaultSetAppearanceModeUseCase(userSettings: settings, applier: applier, analytics: analytics)

        useCase.execute(mode: .dark)

        #expect(DefaultFetchAppearanceModeUseCase(userSettings: settings).execute() == .dark)
        #expect(applier.applyCalls.value == [.dark], "고르면 저장과 동시에 적용된다")
        #expect(analytics.trackCalls.value == [.appearanceModeChanged(mode: .dark)])
    }

    @Test func applySavedFollowsSystemFirstThenStoredMode() {
        let useCase = DefaultApplySavedAppearanceModeUseCase(userSettings: settings, applier: applier)

        useCase.execute()
        settings.appearanceMode = .dark
        useCase.execute()

        #expect(applier.applyCalls.value == [.system, .dark])
    }
}
