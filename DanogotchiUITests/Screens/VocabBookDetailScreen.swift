import XCTest

/// 단어장 상세 화면
@MainActor
struct VocabBookDetailScreen {
    let app: XCUIApplication

    var emptyGuide: XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "생성 및 추가해")).firstMatch
    }

    var add: XCUIElement { app.buttons["bookDetail.add"] }
    var startLearning: XCUIElement { app.navigationBars.buttons["학습하기"] }
    var learning: XCUIElement { app.navigationBars.buttons["학습중"] }
    /// 상세 화면의 뒤로 버튼은 제목 없이 표시된다
    var back: XCUIElement { app.navigationBars.buttons.element(boundBy: 0) }
    var actionSheet: XCUIElement { app.sheets.firstMatch }

    func cell(_ word: String) -> XCUIElement {
        app.element("bookDetail.cell.\(word)")
    }

    func more(_ word: String) -> XCUIElement {
        app.buttons["bookDetail.more.\(word)"]
    }

    func save(_ word: String) -> XCUIElement {
        app.buttons["bookDetail.save.\(word)"]
    }

    func text(_ label: String) -> XCUIElement {
        app.staticTexts[label]
    }
}
