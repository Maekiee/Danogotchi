import XCTest

/// 설정 목록, 알림 토글 유지, 문의 안내, 테마 변경 화면 진입, 개인정보 처리방침 열기. 앱스토어 링크는 시뮬레이터에 App Store가 없어 제외
@MainActor
final class SettingUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func test_settingListShowsSectionsAndReminderToggleSurvivesReopen() {
        let app = XCUIApplication.launchMainFlow()
        let close = openSetting(in: app)
        for header in ["일반", "지원 및 피드백", "앱 정보"] {
            XCTAssertTrue(app.staticTexts[header].exists, header)
        }
        XCTAssertTrue(app.element("setting.menu.appVersion").exists)

        let toggle = app.switches["setting.reminderSwitch"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 3))
        XCTAssertEqual(toggle.value as? String, "1")
        toggle.tap()
        XCTAssertTrue(toggle.waitForValue("0"))

        // 닫고 다시 들어와도 꺼진 상태가 남는다
        close.tap()
        XCTAssertTrue(app.buttons["explore.library"].waitForExistence(timeout: 5))
        app.buttons["explore.setting"].tap()
        XCTAssertTrue(toggle.waitForExistence(timeout: 5))
        XCTAssertEqual(toggle.value as? String, "0")
    }

    /// 시뮬레이터에는 메일 계정이 없어 안내 알림이 뜬다
    func test_inquiryWithoutMailAccountShowsGuidance() {
        let app = XCUIApplication.launchMainFlow()
        _ = openSetting(in: app)
        app.element("setting.menu.inquiry").tap()
        let mailAlert = app.alerts["메일 전송 실패"]
        XCTAssertTrue(mailAlert.waitForExistence(timeout: 5))
        mailAlert.buttons["확인"].tap()
        XCTAssertTrue(mailAlert.waitForDisappearance())
    }

    func test_searchThemeMenuOpensThemeScreenAndBackReturns() {
        let app = XCUIApplication.launchMainFlow()
        let close = openSetting(in: app)
        app.element("setting.menu.searchTheme").tap()
        XCTAssertTrue(app.staticTexts["배경 테마를 골라주세요"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["searchTheme.submit"].isHittable)
        app.navigationBars.buttons.element(boundBy: 0).tap()

        XCTAssertTrue(close.waitForExistence(timeout: 5))
        close.tap()
        XCTAssertTrue(app.buttons["explore.library"].waitForExistence(timeout: 5))
    }

    /// 페이지 내용은 외부 서버라 보지 않고, 앱 안 브라우저가 뜨고 닫히는지만 본다
    func test_privacyPolicyOpensInAppBrowserAndCloseReturns() {
        let app = XCUIApplication.launchMainFlow()
        let close = openSetting(in: app)
        let privacy = app.element("setting.menu.privacyPolicy")
        app.scroll(to: privacy)
        privacy.tap()

        // iOS 버전에 따라 "완료"이거나 X("닫기")다
        let done = app.buttons.matching(NSPredicate(format: "label IN %@", ["완료", "닫기", "Done", "Close"])).firstMatch
        XCTAssertTrue(done.waitForExistence(timeout: 10))
        XCTAssertFalse(close.isHittable)
        // 별도 프로세스 화면이라 요소 탭이 전달되지 않는다 — 좌표로 누른다
        done.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(close.waitForHittable())
    }

    private func openSetting(in app: XCUIApplication) -> XCUIElement {
        app.buttons["explore.setting"].tap()
        let close = app.buttons["setting.close"]
        XCTAssertTrue(close.waitForExistence(timeout: 5))
        return close
    }

    /// 화면 모드 세그먼트가 행 안에 다 보이고, 고른 모드가 다시 열어도 남는다
    func test_appearanceSegmentFitsInRowAndKeepsSelection() {
        let app = XCUIApplication.launchMainFlow()
        app.buttons["explore.setting"].tap()
        let close = app.buttons["setting.close"]
        XCTAssertTrue(close.waitForExistence(timeout: 5))

        let row = app.element("setting.menu.appearanceMode")
        let control = app.segmentedControls["setting.appearanceControl"]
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
        XCTAssertTrue(app.buttons["explore.library"].waitForExistence(timeout: 5))
        app.buttons["explore.setting"].tap()
        XCTAssertTrue(control.waitForExistence(timeout: 5))
        XCTAssertTrue(control.buttons["다크"].isSelected)
    }
}
