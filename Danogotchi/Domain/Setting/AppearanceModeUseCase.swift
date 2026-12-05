import Foundation

protocol AppearanceModeUseCase {
    var current: AppearanceMode { get }
    /// 화면 모드 저장 후 앱 전체에 적용
    func set(_ mode: AppearanceMode)
    /// 앱 시작 시 저장된 화면 모드 적용
    func applySaved()
}

final class DefaultAppearanceModeUseCase: AppearanceModeUseCase {
    private let userSettings: UserSettingsRepository
    private let applier: AppearanceApplying

    init(userSettings: UserSettingsRepository, applier: AppearanceApplying) {
        self.userSettings = userSettings
        self.applier = applier
    }

    var current: AppearanceMode {
        return userSettings.appearanceMode
    }

    func set(_ mode: AppearanceMode) {
        userSettings.appearanceMode = mode
        applier.apply(mode)
    }

    func applySaved() {
        applier.apply(userSettings.appearanceMode)
    }
}
