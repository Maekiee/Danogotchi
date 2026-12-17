import ComposableArchitecture
@testable import Danogotchi
import Foundation
import Testing

@MainActor
final class SettingFlowFeatureTests {
    @Test func selectingMenuEmitsActionAndOnlyInquiryBuildsMailBody() async throws {
        let store = makeStore { $0.settingClient.canSendMail = { true } }

        await store.send(.setting(.menuTapped(.searchTheme)))
        await store.receive(\.setting.delegate.menuTapped) {
            $0.path[id: 0] = .searchTheme(SearchThemeFeature.State(mode: .settings))
        }
        #expect(store.state.mailBody == nil)

        await store.send(.setting(.menuTapped(.inquiry)))
        await store.receive(\.setting.delegate.menuTapped)
        await store.receive(\.inquiryResponse) {
            $0.mailBody = SettingTestEnvironment().client.mailBody()
        }
        let body = try #require(store.state.mailBody)
        #expect(body.contains("v 1.2.3"))
        #expect(body.contains("iPhone"))
        #expect(body.contains("26.0"))
        #expect(body.contains("TEST-INSTALL-ID"), "문의 ID로 Crashlytics 콘솔에서 찾을 수 있어야 한다")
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
        #expect(store.state.mailBody == nil)
    }

    @Test func sentMailAlertsAfterComposerIsDismissed() async {
        let store = makeStore()
        await store.send(.inquiryResponse(mailBody: "본문")) {
            $0.mailBody = "본문"
        }

        await store.send(.mailFinished(.success(true))) {
            $0.mailBody = nil
            $0.isMailSent = true
        }
        #expect(store.state.alert == nil)

        await store.send(.mailDismissed) {
            $0.isMailSent = false
            $0.alert = .notice(title: TextState("메일 전송 성공"), TextState("메일이 성공적으로 전송 되었습니다."))
        }
    }

    @Test func cancelledOrFailedMailDoesNotAlertAndFailureIsReported() async {
        let environment = SettingTestEnvironment()
        let store = makeStore(environment)

        await store.send(.inquiryResponse(mailBody: "본문")) {
            $0.mailBody = "본문"
        }
        await store.send(.mailFinished(.success(false))) {
            $0.mailBody = nil
        }
        await store.send(.mailDismissed)
        #expect(store.state.alert == nil)
        #expect(environment.reportCount.value == 0)

        await store.send(.inquiryResponse(mailBody: "본문")) {
            $0.mailBody = "본문"
        }
        await store.send(.mailFinished(.failure(CocoaError(.fileWriteUnknown)))) {
            $0.mailBody = nil
        }
        await store.send(.mailDismissed)
        #expect(store.state.alert == nil)
        #expect(environment.reportCount.value == 1)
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
    }

    @Test func settingMyPhotoPushesPhotoThemeScreen() async throws {
        let store = makeStore()
        let themeID = try await pushThemeSearch(store)
        await store.send(.path(.element(id: themeID, action: .searchTheme(.delegate(.myPhotoTapped))))) {
            $0.path.append(.photoTheme(PhotoThemeFeature.State()))
        }
        #expect(store.state.path.count == 2)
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
    }

    @Test func closeIsHandedToPresenter() async {
        let store = makeStore()
        await store.send(.setting(.closeButtonTapped))
        await store.receive(\.setting.delegate.close)
        await store.receive(\.delegate.close)
    }

    private func pushThemeSearch(_ store: TestStoreOf<SettingFlowFeature>) async throws -> StackElementID {
        await store.send(.setting(.delegate(.menuTapped(.searchTheme)))) {
            $0.path.append(.searchTheme(SearchThemeFeature.State(mode: .settings)))
        }
        return try #require(store.state.path.ids.last)
    }

    private func makeStore(
        _ environment: SettingTestEnvironment = SettingTestEnvironment(),
        dependencies: (inout DependencyValues) -> Void = { _ in }
    ) -> TestStoreOf<SettingFlowFeature> {
        TestStore(initialState: SettingFlowFeature.State()) {
            SettingFlowFeature()
        } withDependencies: {
            $0.settingClient = environment.client
            dependencies(&$0)
        }
    }
}
