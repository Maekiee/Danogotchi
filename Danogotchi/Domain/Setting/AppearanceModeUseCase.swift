import Foundation

@MainActor
protocol AppearanceModeUseCase: Sendable {
    nonisolated var current: AppearanceMode { get }
    /// 화면 모드 저장 후 앱 전체에 적용
    func set(_ mode: AppearanceMode)
    /// 앱 시작 시 저장된 화면 모드 적용
    func applySaved()
}

final class DefaultAppearanceModeUseCase: AppearanceModeUseCase {
    private let userSettings: UserSettingsRepository
    private let applier: AppearanceApplying
    private let analytics: AnalyticsTracking

    init(userSettings: UserSettingsRepository, applier: AppearanceApplying, analytics: AnalyticsTracking) {
        self.userSettings = userSettings
        self.applier = applier
        self.analytics = analytics
    }

    nonisolated var current: AppearanceMode {
        userSettings.appearanceMode
    }

    func set(_ mode: AppearanceMode) {
        userSettings.appearanceMode = mode
        applier.apply(mode)
        analytics.track(.appearanceModeChanged(mode: mode))
    }

    func applySaved() {
        applier.apply(userSettings.appearanceMode)
    }
}
