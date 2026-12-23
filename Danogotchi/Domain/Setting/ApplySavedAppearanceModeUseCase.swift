import Foundation

@MainActor
protocol ApplySavedAppearanceModeUseCase: Sendable {
    /// 앱 시작 시 저장된 화면 모드 적용
    func execute()
}

struct DefaultApplySavedAppearanceModeUseCase: ApplySavedAppearanceModeUseCase {
    let userSettings: UserSettingsRepository
    let applier: AppearanceApplying

    func execute() {
        applier.apply(userSettings.appearanceMode)
    }
}
