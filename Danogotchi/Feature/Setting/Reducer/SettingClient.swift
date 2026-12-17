import ComposableArchitecture
import Foundation
import MessageUI

@DependencyClient
struct SettingClient {
    var appVersion: @Sendable () -> String = { "" }
    var isReminderEnabled: @Sendable () -> Bool = { false }
    /// 학습 기록을 viewContext로 읽으므로 메인에서 실행
    var setReminderEnabled: @MainActor @Sendable (_ isEnabled: Bool) throws -> Void
    var appearanceMode: @Sendable () -> AppearanceMode = { .system }
    /// 창에 바로 적용하므로 메인에서 실행
    var setAppearanceMode: @MainActor @Sendable (_ mode: AppearanceMode) -> Void
    var canSendMail: @MainActor @Sendable () -> Bool = { false }
    /// 문의 메일 본문
    var mailBody: @Sendable () -> String = { "" }
    var reportError: @Sendable (Error) -> Void
}

extension SettingClient: TestDependencyKey {
    static let testValue = Self()
}

extension SettingClient {
    static func live(
        appEnv: AppEnvProvider,
        studyReminderUseCase: StudyReminderUseCase,
        appearanceModeUseCase: AppearanceModeUseCase,
        reportError: @escaping @Sendable (Error) -> Void
    ) -> Self {
        Self(
            appVersion: { appEnv.appVersionDisplay },
            isReminderEnabled: { studyReminderUseCase.isEnabled },
            setReminderEnabled: { try studyReminderUseCase.setEnabled($0) },
            appearanceMode: { appearanceModeUseCase.current },
            setAppearanceMode: { appearanceModeUseCase.set($0) },
            canSendMail: { MFMailComposeViewController.canSendMail() },
            mailBody: {
                String(localized: """
                궁금하신 점이나 불편 사항을 편하게 남겨주세요.
                
                
                
                
                -------------------
                앱 버전: \(appEnv.appVersionDisplay)
                기기: \(appEnv.deviceModel)
                OS 버전: \(appEnv.systemVersion)
                문의 ID: \(appEnv.installationID)
                -------------------
                """)
            },
            reportError: reportError
        )
    }
}

extension DependencyValues {
    var settingClient: SettingClient {
        get { self[SettingClient.self] }
        set { self[SettingClient.self] = newValue }
    }
}
