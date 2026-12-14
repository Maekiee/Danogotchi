import XCTest

/// 배경 테마 검색 화면 (온보딩·설정 공용)
@MainActor
struct SearchThemeScreen {
    let app: XCUIApplication

    var title: XCUIElement { app.staticTexts["배경 테마를 골라주세요"] }
    var myPhoto: XCUIElement { app.buttons["searchTheme.myPhoto"] }
    /// 라벨로 찾는 내 사진 버튼
    var myPhotoByLabel: XCUIElement { app.buttons["내 사진으로 지정"] }
    var submit: XCUIElement { app.buttons["searchTheme.submit"] }
    var searchField: XCUIElement { app.textFields["searchTheme.searchField"] }
    var results: XCUIElement { app.scrollViews.firstMatch }
    var back: XCUIElement { app.navigationBars.buttons.element(boundBy: 0) }
    var firstResult: XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH %@", "searchTheme.cell.")).firstMatch
    }

    /// 이름은 "<검색어>-<페이지>-<순번>"
    func cell(_ name: String) -> XCUIElement {
        app.element("searchTheme.cell.\(name)")
    }
}
