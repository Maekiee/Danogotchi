import XCTest

/// 설정 목록, 알림 토글 유지, 문의 안내, 테마 변경 화면 진입, 개인정보 처리방침 열기. 앱스토어 링크는 시뮬레이터에 App Store가 없어 제외
@MainActor
final class SettingUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func test_settingListShowsSectionsAndReminderToggleSurvivesReopen() {
        let app = XCUIApplication.launchMainFlow()
        let explore = ExploreVocabScreen(app: app)
        let setting = SettingScreen(app: app)
        let close = openSetting(in: app)
        for header in ["일반", "지원 및 피드백", "앱 정보"] {
            XCTAssertTrue(setting.header(header).exists, header)
        }
        XCTAssertTrue(setting.menu("appVersion").exists)

        let toggle = setting.reminderSwitch
        XCTAssertTrue(toggle.waitForExistence(timeout: 3))
        XCTAssertEqual(toggle.value as? String, "1")
        toggle.tap()
        XCTAssertTrue(toggle.waitForValue("0"))

        // 닫고 다시 들어와도 꺼진 상태가 남는다
        close.tap()
        XCTAssertTrue(explore.library.waitForExistence(timeout: 5))
        explore.setting.tap()
        XCTAssertTrue(toggle.waitForExistence(timeout: 5))
        XCTAssertEqual(toggle.value as? String, "0")
    }

    /// 시뮬레이터에는 메일 계정이 없어 안내 알림이 뜬다
    func test_inquiryWithoutMailAccountShowsGuidance() {
        let app = XCUIApplication.launchMainFlow()
        let setting = SettingScreen(app: app)
        _ = openSetting(in: app)
        setting.menu("inquiry").tap()
        let mailAlert = setting.mailAlert
        XCTAssertTrue(mailAlert.waitForExistence(timeout: 5))
        mailAlert.buttons["확인"].tap()
        XCTAssertTrue(mailAlert.waitForDisappearance())
    }

    func test_searchThemeMenuOpensThemeScreenAndBackReturns() {
        let app = XCUIApplication.launchMainFlow()
        let searchTheme = SearchThemeScreen(app: app)
        let close = openSetting(in: app)
        SettingScreen(app: app).menu("searchTheme").tap()
        XCTAssertTrue(searchTheme.title.waitForExistence(timeout: 5))
        XCTAssertFalse(searchTheme.submit.isHittable)
        searchTheme.back.tap()

        XCTAssertTrue(close.waitForExistence(timeout: 5))
        close.tap()
        XCTAssertTrue(ExploreVocabScreen(app: app).library.waitForExistence(timeout: 5))
    }

    /// 페이지 내용은 외부 서버라 보지 않고, 앱 안 브라우저가 뜨고 닫히는지만 본다
    func test_privacyPolicyOpensInAppBrowserAndCloseReturns() {
        let app = XCUIApplication.launchMainFlow()
        let setting = SettingScreen(app: app)
        let close = openSetting(in: app)
        let privacy = setting.menu("privacyPolicy")
        app.scroll(to: privacy)
        privacy.tap()

        let done = setting.browserDone
        XCTAssertTrue(done.waitForExistence(timeout: 10))
        XCTAssertFalse(close.isHittable)
        // 별도 프로세스 화면이라 요소 탭이 전달되지 않는다 — 좌표로 누른다
        done.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(close.waitForHittable())
    }

    private func openSetting(in app: XCUIApplication) -> XCUIElement {
        ExploreVocabScreen(app: app).setting.tap()
        let close = SettingScreen(app: app).close
        XCTAssertTrue(close.waitForExistence(timeout: 5))
        return close
    }

    /// 화면 모드 세그먼트가 행 안에 다 보이고, 고른 모드가 다시 열어도 남는다
    func test_appearanceSegmentFitsInRowAndKeepsSelection() {
        let app = XCUIApplication.launchMainFlow()
        let explore = ExploreVocabScreen(app: app)
        let setting = SettingScreen(app: app)
        explore.setting.tap()
        let close = setting.close
        XCTAssertTrue(close.waitForExistence(timeout: 5))

        let row = setting.menu("appearanceMode")
        let control = setting.appearanceControl
        XCTAssertTrue(control.waitForExistence(timeout: 3))
        // 오른쪽 끝이 행 밖으로 나가면 마지막 세그먼트가 가려진다
        XCTAssertLessThanOrEqual(control.frame.maxX, row.frame.maxX)
        for label in ["시스템", "라이트", "다크"] {
            XCTAssertTrue(control.buttons[label].isHittable, label)
        }
        XCTAssertTrue(control.buttons["시스템"].isSelected, "첫 실행은 시스템 설정을 따른다")

        control.buttons["다크"].tap()
        XCTAssertTrue(control.buttons["다크"].isSelected)

        // 닫고 다시 들어와도 다크가 남는다
        close.tap()
        XCTAssertTrue(explore.library.waitForExistence(timeout: 5))
        explore.setting.tap()
        XCTAssertTrue(control.waitForExistence(timeout: 5))
        XCTAssertTrue(control.buttons["다크"].isSelected)
    }
}
