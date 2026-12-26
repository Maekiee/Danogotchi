import Foundation

@MainActor
public protocol SetAppearanceModeUseCase: Sendable {
    /// 화면 모드 저장 후 앱 전체에 적용
    func execute(mode: AppearanceMode)
}

public struct DefaultSetAppearanceModeUseCase: SetAppearanceModeUseCase {
    let userSettings: UserSettingsRepository
    let applier: AppearanceApplying
    let analytics: AnalyticsTracking

    public init(userSettings: UserSettingsRepository, applier: AppearanceApplying, analytics: AnalyticsTracking) {
        self.userSettings = userSettings
        self.applier = applier
        self.analytics = analytics
    }

    public func execute(mode: AppearanceMode) {
        userSettings.appearanceMode = mode
        applier.apply(mode)
        analytics.track(.appearanceModeChanged(mode: mode))
    }
}
