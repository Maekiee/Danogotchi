import XCTest

/// 학습 완료 화면
@MainActor
struct CompleteQuizScreen {
    let app: XCUIApplication

    var title: XCUIElement { app.staticTexts["completeQuiz.title"] }
    var primary: XCUIElement { app.buttons["completeQuiz.primary"] }
    var secondary: XCUIElement { app.buttons["completeQuiz.secondary"] }
    /// "n / 20" 형태의 점수
    var score: XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label MATCHES %@", "^[0-9]+ / 20$")).firstMatch
    }

    var endButtons: XCUIElementQuery {
        app.buttons.matching(NSPredicate(format: "label == %@", "학습 끝내기"))
    }

    func text(_ label: String) -> XCUIElement {
        app.staticTexts[label]
    }
}
