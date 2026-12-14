import ComposableArchitecture
import Foundation

final class SettingDIContainer {
    private let dependencies: AppDependencies

    init(dependencies: AppDependencies) {
        self.dependencies = dependencies
    }

    var reportError: @Sendable (Error) -> Void { dependencies.reportError }

    var screenAspectRatio: CGFloat { dependencies.screenPixelSize.width / dependencies.screenPixelSize.height }

    func makeSettingTabViewModel() -> SettingTabViewModel {
        SettingTabViewModel(
            appEnv: DefaultAppEnvProvider(installationID: DefaultInstallationIDRepository().installationID),
            studyReminderUseCase: dependencies.makeStudyReminderUseCase(),
            appearanceModeUseCase: dependencies.makeAppearanceModeUseCase()
        )
    }

    func makeSearchThemeViewModel() -> SearchThemeViewModel {
        dependencies.makeSearchThemeViewModel()
    }

    /// 이 흐름의 클라이언트 live 값 설치
    func installLiveClients(into _: inout DependencyValues) {}
}
