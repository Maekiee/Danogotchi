import Foundation

@MainActor
public protocol ApplySavedAppearanceModeUseCase: Sendable {
    /// 앱 시작 시 저장된 화면 모드 적용
    func execute()
}

public struct DefaultApplySavedAppearanceModeUseCase: ApplySavedAppearanceModeUseCase {
    let userSettings: UserSettingsRepository
    let applier: AppearanceApplying

    public init(userSettings: UserSettingsRepository, applier: AppearanceApplying) {
        self.userSettings = userSettings
        self.applier = applier
    }

    public func execute() {
        applier.apply(userSettings.appearanceMode)
    }
}
