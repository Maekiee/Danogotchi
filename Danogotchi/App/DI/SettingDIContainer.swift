import ComposableArchitecture
import Foundation

@MainActor
final class SettingDIContainer {
    private let dependencies: AppDependencies

    init(dependencies: AppDependencies) {
        self.dependencies = dependencies
    }

    var screenAspectRatio: CGFloat { dependencies.screenSize.pixels.width / dependencies.screenSize.pixels.height }

    /// 이 흐름의 클라이언트 live 값 설치
    func installLiveClients(into values: inout DependencyValues) {
        values.settingClient = .live(
            appEnv: DefaultAppEnvProvider(installationID: DefaultInstallationIDRepository().installationID),
            studyReminderUseCase: dependencies.makeStudyReminderUseCase(),
            appearanceModeUseCase: dependencies.makeAppearanceModeUseCase(),
            reportError: dependencies.reportError
        )
    }
}
