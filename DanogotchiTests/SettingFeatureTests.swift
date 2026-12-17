import ComposableArchitecture
@testable import Danogotchi
import Foundation
import Testing

@MainActor
final class SettingFeatureTests {
    @Test func versionComesFromEnvironment() async {
        let store = makeStore(SettingTestEnvironment())
        await store.send(.appeared) {
            $0.appVersion = "v 1.2.3"
            $0.isReminderOn = true
        }
    }

    @Test func reminderStateStartsFromUseCaseAndFollowsSuccessfulToggle() async {
        let environment = SettingTestEnvironment(reminderEnabled: false)
        let store = makeStore(environment)
        await store.send(.appeared) {
            $0.appVersion = "v 1.2.3"
        }
        #expect(store.state.isReminderOn == false)

        await store.send(.binding(.set(\.isReminderOn, true))) {
            $0.isReminderOn = true
        }
        await store.receive(\.reminderResponse)
        #expect(environment.reminder.setCalls == [true])

        await store.send(.binding(.set(\.isReminderOn, false))) {
            $0.isReminderOn = false
        }
        await store.receive(\.reminderResponse)
        #expect(environment.reminder.isEnabled == false)
    }

    @Test func failedToggleAlertsAndRevertsToStoredValue() async {
        let environment = SettingTestEnvironment(reminderEnabled: true)
        environment.reminder.failsSetEnabled = true
        let store = makeStore(environment)
        await store.send(.appeared) {
            $0.appVersion = "v 1.2.3"
            $0.isReminderOn = true
        }

        await store.send(.binding(.set(\.isReminderOn, false))) {
            $0.isReminderOn = false
        }
        await store.receive(\.reminderResponse) {
            // 스위치는 실제 저장값으로 되돌아간다
            $0.isReminderOn = true
            $0.alert = .notice(TextState("알림 설정을 변경하지 못했어요. 다시 시도해주세요."))
        }
    }

    @Test func appearanceModeStartsFromUseCaseAndPersistsSelection() async {
        let environment = SettingTestEnvironment(appearanceMode: .light)
        let store = makeStore(environment)
        await store.send(.appeared) {
            $0.appVersion = "v 1.2.3"
            $0.isReminderOn = true
            $0.appearanceMode = .light
        }

        await store.send(.binding(.set(\.appearanceMode, .dark))) {
            $0.appearanceMode = .dark
        }
        await store.finish()
        #expect(environment.appearance.setCalls == [.dark])

        await store.send(.binding(.set(\.appearanceMode, .system))) {
            $0.appearanceMode = .system
        }
        await store.finish()
        #expect(environment.appearance.current == .system)
    }

    @Test func menuAndCloseAreHandedToFlow() async {
        let store = makeStore(SettingTestEnvironment())
        await store.send(.menuTapped(.searchTheme))
        await store.receive(\.delegate.menuTapped)
        await store.send(.closeButtonTapped)
        await store.receive(\.delegate.close)
    }

    private func makeStore(_ environment: SettingTestEnvironment) -> TestStoreOf<SettingFeature> {
        TestStore(initialState: SettingFeature.State()) {
            SettingFeature()
        } withDependencies: {
            $0.settingClient = environment.client
        }
    }
}
