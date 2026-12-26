import ComposableArchitecture
@testable import DesignSystem
@testable import Domain
@testable import FeatureSetup
@testable import FeatureSupport
import Foundation
import Testing

@MainActor
final class SettingFeatureTests {
    private let appInfo = AppInfo(appVersion: "1.2.3", deviceModel: "iPhone", systemVersion: "26.0", installationID: "ID")

    @Test func appearShowsStoredValues() async {
        let store = makeStore {
            $0.appInfo = { [appInfo] in appInfo }
            $0.isReminderEnabled = { true }
            $0.appearanceMode = { .light }
        }
        await store.send(.appeared) {
            $0.appInfo = self.appInfo
            $0.isReminderOn = true
            $0.appearanceMode = .light
        }
        await store.finish()
    }

    @Test func versionTitleFallsBackWhenVersionIsUnknown() {
        #expect(appInfo.versionTitle == "v 1.2.3")
        #expect(AppInfo(appVersion: nil, deviceModel: "", systemVersion: "", installationID: "").versionTitle == "N/A")
    }

    @Test func reminderToggleIsSaved() async {
        let saved = LockIsolated(false)
        let store = makeStore {
            $0.isReminderEnabled = { saved.value }
            $0.setReminderEnabled = { saved.setValue($0) }
        }
        for isOn in [true, false] {
            await store.send(.reminderToggled(isOn)) {
                $0.isReminderOn = isOn
            }
            await store.receive(\.reminderResponse)
            #expect(saved.value == isOn)
        }
        await store.finish()
    }

    @Test func failedToggleAlertsAndRevertsToStoredValue() async {
        let reportCount = LockIsolated(0)
        let store = makeStore(state: SettingFeature.State(isReminderOn: true)) {
            $0.isReminderEnabled = { true }
            $0.setReminderEnabled = { _ in throw CocoaError(.fileWriteOutOfSpace) }
            $0.reportError = { _ in reportCount.withValue { $0 += 1 } }
        }
        await store.send(.reminderToggled(false)) {
            $0.isReminderOn = false
        }
        await store.receive(\.reminderResponse) {
            $0.isReminderOn = true
            $0.alert = .notice(TextState("알림 설정을 변경하지 못했어요. 다시 시도해주세요."))
        }
        #expect(reportCount.value == 1)
        await store.finish()
    }

    @Test func selectedAppearanceModeIsSaved() async {
        let saved = LockIsolated<[AppearanceMode]>([])
        let store = makeStore {
            $0.setAppearanceMode = { mode in saved.withValue { $0.append(mode) } }
        }
        await store.send(.appearanceModeSelected(.dark)) {
            $0.appearanceMode = .dark
        }
        .finish()
        await store.send(.appearanceModeSelected(.system)) {
            $0.appearanceMode = .system
        }
        .finish()
        #expect(saved.value == [.dark, .system])
        await store.finish()
    }

    @Test func menuAndCloseAreHandedToFlow() async {
        let store = makeStore()
        await store.send(.menuTapped(.searchTheme))
        await store.receive(\.delegate.menuTapped, .searchTheme)
        await store.send(.closeButtonTapped)
        await store.receive(\.delegate.close)
        await store.finish()
    }

    private func makeStore(
        state: SettingFeature.State = SettingFeature.State(), _ update: (inout SettingClient) -> Void = { _ in }
    ) -> TestStoreOf<SettingFeature> {
        TestStore(initialState: state) {
            SettingFeature()
        } withDependencies: {
            update(&$0.settingClient)
        }
    }
}
