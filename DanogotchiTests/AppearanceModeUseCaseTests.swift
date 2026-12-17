@testable import Danogotchi
import Foundation
import Testing

@MainActor
final class AppearanceModeUseCaseTests {
    private final class RecordingAppearanceApplier: AppearanceApplying {
        private(set) var applied: [AppearanceMode] = []
        func apply(_ mode: AppearanceMode) { applied.append(mode) }
    }

    @Test func setSavesAndAppliesAndApplySavedRestoresStoredMode() {
        let settings = TestUserSettings()
        let applier = RecordingAppearanceApplier()
        let analytics = SpyAnalyticsTracker()
        let useCase = DefaultAppearanceModeUseCase(userSettings: settings, applier: applier, analytics: analytics)

        useCase.applySaved()
        #expect(applier.applied == [.system], "첫 실행은 시스템 설정을 따른다")

        useCase.set(.dark)
        #expect(settings.appearanceMode == .dark)
        #expect(applier.applied == [.system, .dark], "고르면 저장과 동시에 적용된다")
        #expect(analytics.events == [.appearanceModeChanged(mode: .dark)], "applySaved는 기록하지 않는다")

        // 다시 실행하면 저장된 모드가 적용된다
        DefaultAppearanceModeUseCase(userSettings: settings, applier: applier, analytics: NoopAnalyticsTracker()).applySaved()
        #expect(applier.applied.last == .dark)
    }
}
