import ComposableArchitecture
@testable import Danogotchi
import Foundation

/// 값을 바꿔 가며 쓰는 유스케이스로 만든 설정 클라이언트
final class SettingTestEnvironment {
    let reminder: ControlledReminderUseCase
    let appearance: ControlledAppearanceModeUseCase
    let reportCount = LockIsolated(0)

    init(reminderEnabled: Bool = true, appearanceMode: AppearanceMode = .system) {
        reminder = ControlledReminderUseCase(isEnabled: reminderEnabled)
        appearance = ControlledAppearanceModeUseCase(current: appearanceMode)
    }

    var client: SettingClient {
        .live(
            appEnv: TestAppEnvProvider(),
            studyReminderUseCase: reminder,
            appearanceModeUseCase: appearance,
            reportError: { [reportCount] _ in reportCount.withValue { $0 += 1 } }
        )
    }
}

struct TestAppEnvProvider: AppEnvProvider {
    let appVersion = "1.2.3"
    let appVersionDisplay = "v 1.2.3"
    let deviceModel = "iPhone"
    let systemVersion = "26.0"
    let installationID = "TEST-INSTALL-ID"
}

final class ControlledReminderUseCase: StudyReminderUseCase {
    var isEnabled: Bool
    var failsSetEnabled = false
    private(set) var setCalls: [Bool] = []

    init(isEnabled: Bool) { self.isEnabled = isEnabled }

    func setEnabled(_ isEnabled: Bool) throws {
        setCalls.append(isEnabled)
        if failsSetEnabled { throw CocoaError(.fileWriteOutOfSpace) }
        self.isEnabled = isEnabled
    }

    func refresh() throws {}
}

final class ControlledAppearanceModeUseCase: AppearanceModeUseCase {
    private(set) var current: AppearanceMode
    private(set) var setCalls: [AppearanceMode] = []

    init(current: AppearanceMode) { self.current = current }

    func set(_ mode: AppearanceMode) {
        setCalls.append(mode)
        current = mode
    }

    func applySaved() {}
}
