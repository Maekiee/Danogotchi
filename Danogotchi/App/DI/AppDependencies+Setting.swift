import ComposableArchitecture
import Foundation

extension AppDependencies {
    /// 설정 흐름의 클라이언트 live 값 설치
    func installSettingClients(into values: inout DependencyValues) {
        values.settingClient = .live(
            appEnv: DefaultAppEnvProvider(installationID: DefaultInstallationIDRepository().installationID),
            studyReminderUseCase: makeStudyReminderUseCase(),
            appearanceModeUseCase: makeAppearanceModeUseCase(),
            reportError: reportError
        )
    }
}
