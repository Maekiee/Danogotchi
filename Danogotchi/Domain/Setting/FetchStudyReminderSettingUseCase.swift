import Foundation

protocol FetchStudyReminderSettingUseCase: Sendable {
    /// 학습 알림을 켰는지 조회
    func execute() -> Bool
}

struct DefaultFetchStudyReminderSettingUseCase: FetchStudyReminderSettingUseCase {
    let userSettings: UserSettingsRepository

    func execute() -> Bool {
        userSettings.isStudyReminderEnabled
    }
}
