import ComposableArchitecture
import Domain
import Foundation
import MessageUI

@DependencyClient
public struct SettingClient: Sendable {
    var appInfo: @Sendable () -> AppInfo = {
        AppInfo(appVersion: nil, deviceModel: "", systemVersion: "", installationID: "")
    }

    var isReminderEnabled: @Sendable () -> Bool = { false }
    var setReminderEnabled: @MainActor @Sendable (_ isEnabled: Bool) throws -> Void
    var appearanceMode: @Sendable () -> AppearanceMode = { .system }
    var setAppearanceMode: @MainActor @Sendable (_ mode: AppearanceMode) -> Void
    var canSendMail: @MainActor @Sendable () -> Bool = { false }
    var reportError: @Sendable (Error) -> Void
}

extension SettingClient: TestDependencyKey {
    public static let testValue = Self()
}

extension SettingClient {
    public static func live(
        fetchAppInfoUseCase: FetchAppInfoUseCase,
        fetchStudyReminderSettingUseCase: FetchStudyReminderSettingUseCase,
        setStudyReminderUseCase: SetStudyReminderUseCase,
        fetchAppearanceModeUseCase: FetchAppearanceModeUseCase,
        setAppearanceModeUseCase: SetAppearanceModeUseCase,
        reportError: @escaping @Sendable (Error) -> Void
    ) -> Self {
        Self(
            appInfo: { fetchAppInfoUseCase.execute() },
            isReminderEnabled: { fetchStudyReminderSettingUseCase.execute() },
            setReminderEnabled: { try setStudyReminderUseCase.execute(isEnabled: $0) },
            appearanceMode: { fetchAppearanceModeUseCase.execute() },
            setAppearanceMode: { setAppearanceModeUseCase.execute(mode: $0) },
            canSendMail: { MFMailComposeViewController.canSendMail() },
            reportError: reportError
        )
    }
}

extension DependencyValues {
    public var settingClient: SettingClient {
        get { self[SettingClient.self] }
        set { self[SettingClient.self] = newValue }
    }
}
