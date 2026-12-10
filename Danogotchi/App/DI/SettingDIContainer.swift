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

    func makePhotoThemeFeature(
        onThemeSaved: @escaping @MainActor @Sendable () -> Void,
        onClose: @escaping @MainActor @Sendable () -> Void = {}
    ) -> PhotoThemeFeature {
        dependencies.makePhotoThemeFeature(onThemeSaved: onThemeSaved, onClose: onClose)
    }
}
