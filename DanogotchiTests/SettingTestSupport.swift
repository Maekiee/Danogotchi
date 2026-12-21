import ComposableArchitecture
@testable import Danogotchi
import Foundation

/// 값을 바꿔 가며 쓰는 유스케이스로 만든 설정 클라이언트
@MainActor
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
    private let enabled: LockIsolated<Bool>
    nonisolated var isEnabled: Bool { enabled.value }
    var failsSetEnabled = false
    private(set) var setCalls: [Bool] = []

    init(isEnabled: Bool) { enabled = LockIsolated(isEnabled) }

    func setEnabled(_ isEnabled: Bool) throws {
        setCalls.append(isEnabled)
        if failsSetEnabled { throw CocoaError(.fileWriteOutOfSpace) }
        enabled.setValue(isEnabled)
    }

    func refresh() throws {}
}

final class ControlledAppearanceModeUseCase: AppearanceModeUseCase {
    private let saved: LockIsolated<AppearanceMode>
    nonisolated var current: AppearanceMode { saved.value }
    private(set) var setCalls: [AppearanceMode] = []

    init(current: AppearanceMode) { saved = LockIsolated(current) }

    func set(_ mode: AppearanceMode) {
        setCalls.append(mode)
        saved.setValue(mode)
    }

    func applySaved() {}
}
