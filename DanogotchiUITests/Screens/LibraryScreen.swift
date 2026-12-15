import XCTest

/// 단어장 목록 화면
@MainActor
struct LibraryScreen {
    let app: XCUIApplication

    var close: XCUIElement { app.buttons["library.close"] }

    func book(_ id: String) -> XCUIElement {
        app.buttons["library.book.\(id)"]
    }
}
