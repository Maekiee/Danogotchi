import Foundation

protocol FetchAppearanceModeUseCase: Sendable {
    /// 저장된 화면 모드 조회
    func execute() -> AppearanceMode
}

struct DefaultFetchAppearanceModeUseCase: FetchAppearanceModeUseCase {
    let userSettings: UserSettingsRepository

    func execute() -> AppearanceMode {
        userSettings.appearanceMode
    }
}
