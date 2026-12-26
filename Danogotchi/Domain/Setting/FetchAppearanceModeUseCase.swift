import Foundation

public protocol FetchAppearanceModeUseCase: Sendable {
    /// 저장된 화면 모드 조회
    func execute() -> AppearanceMode
}

public struct DefaultFetchAppearanceModeUseCase: FetchAppearanceModeUseCase {
    let userSettings: UserSettingsRepository

    public init(userSettings: UserSettingsRepository) {
        self.userSettings = userSettings
    }

    public func execute() -> AppearanceMode {
        userSettings.appearanceMode
    }
}
