import XCTest

/// 온보딩 알 선택 화면
@MainActor
struct EggSelectionScreen {
    let app: XCUIApplication

    var title: XCUIElement { app.staticTexts["함께할 알을 골라주세요"] }
    var next: XCUIElement { app.buttons["egg.next"] }

    func cell(_ index: Int) -> XCUIElement {
        app.element("egg.cell.\(index)")
    }
}
