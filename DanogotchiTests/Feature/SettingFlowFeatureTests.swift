import ComposableArchitecture
@testable import Danogotchi
@testable import Domain
import Foundation
import Testing

@MainActor
final class SettingFlowFeatureTests {
    private let appInfo = AppInfo(appVersion: "1.2.3", deviceModel: "iPhone", systemVersion: "26.0", installationID: "ID")

    @Test func inquiryOpensMailWithAppInfo() async {
        let store = makeStore {
            $0.settingClient.canSendMail = { true }
            $0.settingClient.appInfo = { [appInfo] in appInfo }
        }
        await store.send(.setting(.menuTapped(.inquiry)))
        await store.receive(\.setting.delegate.menuTapped)
        await store.receive(\.inquiryResponse) {
            $0.inquiryInfo = self.appInfo
        }
        await store.finish()
    }

    @Test func inquiryWithoutMailAccountShowsGuidance() async {
        let store = makeStore { $0.settingClient.canSendMail = { false } }
        await store.send(.setting(.menuTapped(.inquiry)))
        await store.receive(\.setting.delegate.menuTapped)
        await store.receive(\.inquiryResponse) {
            $0.alert = .notice(
                title: TextState("메일 전송 실패"),
                TextState("기기에 메일 계정이 설정되어 있지 않습니다. 아이폰 '설정' 앱에서 메일 계정을 추가해주세요.")
            )
        }
        await store.finish()
    }

    @Test func sentMailAlertsAfterComposerIsDismissed() async {
        let store = makeStore(state: SettingFlowFeature.State(inquiryInfo: appInfo))
        await store.send(.mailFinished(.success(true))) {
            $0.inquiryInfo = nil
            $0.isMailSent = true
        }
        await store.send(.mailDismissed) {
            $0.isMailSent = false
            $0.alert = .notice(title: TextState("메일 전송 성공"), TextState("메일이 성공적으로 전송 되었습니다."))
        }
        await store.finish()
    }

    @Test func cancelledMailDoesNotAlert() async {
        let store = makeStore(state: SettingFlowFeature.State(inquiryInfo: appInfo))
        await store.send(.mailFinished(.success(false))) {
            $0.inquiryInfo = nil
        }
        await store.send(.mailDismissed)
        await store.finish()
    }

    @Test func failedMailIsReportedWithoutAlert() async {
        let reportCount = LockIsolated(0)
        let store = makeStore(state: SettingFlowFeature.State(inquiryInfo: appInfo)) {
            $0.settingClient.reportError = { _ in reportCount.withValue { $0 += 1 } }
        }
        await store.send(.mailFinished(.failure(CocoaError(.fileWriteUnknown)))) {
            $0.inquiryInfo = nil
        }
        await store.send(.mailDismissed)
        #expect(reportCount.value == 1)
        await store.finish()
    }

    @Test func appStoreMenuOpensStoreLinkAndPrivacyPolicyPresentsBrowser() async {
        let opened = LockIsolated<[URL]>([])
        let store = makeStore {
            $0.openURL = OpenURLEffect { url in
                opened.withValue { $0.append(url) }
                return true
            }
        }

        await store.send(.setting(.menuTapped(.appStore)))
        await store.receive(\.setting.delegate.menuTapped)
        await store.finish()
        #expect(opened.value.map(\.absoluteString) == ["itms-apps://itunes.apple.com/app/6753820016"])

        await store.send(.setting(.menuTapped(.privacyPolicy)))
        await store.receive(\.setting.delegate.menuTapped) {
            $0.isPrivacyPolicyPresented = true
        }
    }

    @Test func savedSearchThemePopsBackToSetting() async throws {
        let store = makeStore()
        let themeID = try await pushThemeSearch(store)
        await store.send(.path(.element(id: themeID, action: .searchTheme(.delegate(.themeSaved))))) {
            $0.path.pop(from: themeID)
        }
        #expect(store.state.path.isEmpty)
        await store.finish()
    }

    @Test func settingMyPhotoPushesPhotoThemeScreen() async throws {
        let store = makeStore()
        let themeID = try await pushThemeSearch(store)
        await store.send(.path(.element(id: themeID, action: .searchTheme(.delegate(.myPhotoTapped))))) {
            $0.path.append(.photoTheme(PhotoThemeFeature.State()))
        }
        #expect(store.state.path.count == 2)
        await store.finish()
    }

    @Test func savedPhotoThemePopsToRoot() async throws {
        let store = makeStore()
        let themeID = try await pushThemeSearch(store)
        await store.send(.path(.element(id: themeID, action: .searchTheme(.delegate(.myPhotoTapped))))) {
            $0.path.append(.photoTheme(PhotoThemeFeature.State()))
        }
        let photoID = try #require(store.state.path.ids.last)

        await store.send(.path(.element(id: photoID, action: .photoTheme(.delegate(.themeSaved))))) {
            $0.path.removeAll()
        }
        await store.finish()
    }

    @Test func closeIsHandedToPresenter() async {
        let store = makeStore()
        await store.send(.setting(.closeButtonTapped))
        await store.receive(\.setting.delegate.close)
        await store.receive(\.delegate.close)
        await store.finish()
    }

    private func pushThemeSearch(_ store: TestStoreOf<SettingFlowFeature>) async throws -> StackElementID {
        await store.send(.setting(.delegate(.menuTapped(.searchTheme)))) {
            $0.path.append(.searchTheme(SearchThemeFeature.State(mode: .settings)))
        }
        return try #require(store.state.path.ids.last)
    }

    private func makeStore(
        state: SettingFlowFeature.State = SettingFlowFeature.State(),
        dependencies: (inout DependencyValues) -> Void = { _ in }
    ) -> TestStoreOf<SettingFlowFeature> {
        TestStore(initialState: state) {
            SettingFlowFeature()
        } withDependencies: {
            dependencies(&$0)
        }
    }
}
