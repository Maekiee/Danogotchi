import XCTest

/// 학습 통계 화면과 학습한 단어 목록, 단어 상세 시트
@MainActor
struct StudyStatsScreen {
    let app: XCUIApplication

    var navigationBar: XCUIElement { app.navigationBars["학습 통계"] }
    var back: XCUIElement { navigationBar.buttons.element(boundBy: 0) }
    var close: XCUIElement { app.buttons["학습 통계 닫기"] }
    var retry: XCUIElement { app.buttons["다시 시도"] }
    var wordsMore: XCUIElement { app.buttons["누적 학습 단어 더보기"] }
    var wordsNavigationBar: XCUIElement { app.navigationBars["학습한 단어"] }
    var sort: XCUIElement { app.buttons["studyStats.sort"] }
    var detailCard: XCUIElement { app.element("studyStats.detailCard") }
    var detailSheet: XCUIElement { app.scrollViews["studyStats.wordDetail"] }
    var detailCloseButton: XCUIElement { app.buttons["닫기"] }

    func text(_ label: String) -> XCUIElement {
        app.staticTexts[label]
    }

    func text(beginningWith prefix: String) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", prefix)).firstMatch
    }

    /// 정렬·품사 메뉴 항목
    func option(_ label: String) -> XCUIElement {
        app.buttons[label]
    }

    func button(containing text: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    func topic(_ name: String) -> XCUIElement {
        app.buttons["studyStats.topics.\(name)"]
    }

    func part(_ name: String) -> XCUIElement {
        app.buttons["studyStats.parts.\(name)"]
    }

    func chartMark(_ label: String, value: String) -> XCUIElement {
        app.descendants(matching: .any)
            .matching(NSPredicate(format: "label == %@ AND value == %@", label, value))
            .firstMatch
    }
}
