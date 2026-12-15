import XCTest

/// 내 사진 테마 모달과 그 위에 뜨는 시스템 사진첩
@MainActor
struct PhotoThemeScreen {
    let app: XCUIApplication

    private let closeIdentifier = "photoTheme.close"

    var navigationBar: XCUIElement { app.navigationBars["내 사진으로 지정"] }
    var guide: XCUIElement { app.staticTexts["배경으로 쓸 사진을 골라주세요"] }
    var confirm: XCUIElement { app.buttons["이미지 테마로 지정"] }
    var close: XCUIElement { app.buttons[closeIdentifier] }
    var openPicker: XCUIElement { app.buttons["사진첩에서 사진 고르기"] }
    /// 시뮬레이터 기본 사진 중 첫 장 — 사진첩 격자 칸의 시스템 식별자
    var firstPickerPhoto: XCUIElement { app.images.matching(identifier: "PXGGridLayout-Info").firstMatch }

    /// iOS 버전에 따라 사진첩 버튼이 "취소"이거나 X("닫기")다 — 모달의 닫기 버튼은 제외
    var pickerDismiss: XCUIElement {
        let predicate = NSPredicate(format: "label IN %@ AND identifier != %@",
                                    ["취소", "닫기", "Cancel", "Close"], closeIdentifier)
        return app.buttons.matching(predicate).firstMatch
    }
}
