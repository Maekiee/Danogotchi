import ComposableArchitecture
import Data
import Domain
import FeatureSetup
import Foundation

extension AppDependencies {
    /// 설정 흐름의 클라이언트 live 값 설치
    func installSettingClients(into values: inout DependencyValues) {
        values.settingClient = .live(
            fetchAppInfoUseCase: DefaultFetchAppInfoUseCase(
                appEnv: DefaultAppEnvProvider(installationID: DefaultInstallationIDRepository().installationID)
            ),
            fetchStudyReminderSettingUseCase: DefaultFetchStudyReminderSettingUseCase(userSettings: userSettingsRepository),
            setStudyReminderUseCase: DefaultSetStudyReminderUseCase(
                userSettings: userSettingsRepository,
                learningHistoryRepository: makeLearningHistoryRepository(),
                scheduler: DefaultLocalNotificationScheduler(),
                analytics: analytics,
                now: Date.init
            ),
            fetchAppearanceModeUseCase: DefaultFetchAppearanceModeUseCase(userSettings: userSettingsRepository),
            setAppearanceModeUseCase: DefaultSetAppearanceModeUseCase(
                userSettings: userSettingsRepository,
                applier: appearanceApplier,
                analytics: analytics
            ),
            reportError: reportError
        )
    }
}
