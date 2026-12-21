import XCTest

/// 퀴즈 화면
@MainActor
struct QuizScreen {
    let app: XCUIApplication

    var progress: XCUIElement { app.staticTexts["quiz.progressTitle"] }
    var question: XCUIElement { app.staticTexts["quiz.question"] }
    var choices: XCUIElementQuery {
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "quiz.choice."))
    }

    var close: XCUIElement { app.buttons["quiz.close"] }
    var stopAlert: XCUIElement { app.alerts["학습 중단"] }
    var saveFailureAlert: XCUIElement { app.alerts["저장 실패"] }

    func choice(_ index: Int) -> XCUIElement {
        app.buttons["quiz.choice.\(index)"]
    }
}
