import XCTest

/// 설정 화면과 거기서 여는 앱 안 브라우저
@MainActor
struct SettingScreen {
    let app: XCUIApplication

    var close: XCUIElement { app.buttons["setting.close"] }
    var reminderSwitch: XCUIElement { app.switches["setting.reminderSwitch"] }
    var appearanceControl: XCUIElement { app.segmentedControls["setting.appearanceControl"] }
    var mailAlert: XCUIElement { app.alerts["메일 전송 실패"] }
    /// iOS 버전에 따라 "완료"이거나 X("닫기")다. 아래에 남아 있는 설정의 닫기 버튼은 뺀다
    var browserDone: XCUIElement {
        app.buttons.matching(NSPredicate(
            format: "label IN %@ AND identifier != %@", ["완료", "닫기", "Done", "Close"], "setting.close"
        )).firstMatch
    }

    func header(_ label: String) -> XCUIElement {
        app.staticTexts[label]
    }

    func menu(_ name: String) -> XCUIElement {
        app.element("setting.menu.\(name)")
    }
}
