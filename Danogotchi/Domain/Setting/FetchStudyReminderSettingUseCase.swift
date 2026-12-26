import Foundation

public protocol FetchStudyReminderSettingUseCase: Sendable {
    /// 학습 알림을 켰는지 조회
    func execute() -> Bool
}

public struct DefaultFetchStudyReminderSettingUseCase: FetchStudyReminderSettingUseCase {
    let userSettings: UserSettingsRepository

    public init(userSettings: UserSettingsRepository) {
        self.userSettings = userSettings
    }

    public func execute() -> Bool {
        userSettings.isStudyReminderEnabled
    }
}
