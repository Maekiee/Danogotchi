import XCTest

/// 단어 둘러보기(메인) 화면
@MainActor
struct ExploreVocabScreen {
    let app: XCUIApplication

    var library: XCUIElement { app.buttons["explore.library"] }
    var studyStats: XCUIElement { app.buttons["explore.studyStats"] }
    var setting: XCUIElement { app.buttons["explore.setting"] }
    var pet: XCUIElement { app.buttons["explore.pet"] }
    var startLearning: XCUIElement { app.buttons["explore.startLearning"] }
    /// 루프용 복제 카드까지 포함한 발음 버튼 전체
    var speakButtons: XCUIElementQuery { app.buttons.matching(identifier: "explore.speak") }
    /// 루프용 복제 카드까지 포함한 저장 버튼 전체
    var saveButtons: XCUIElementQuery { app.buttons.matching(identifier: "explore.save") }
    var firstSave: XCUIElement { app.buttons["explore.save"].firstMatch }

    func saveButton(for word: String) -> XCUIElement {
        let predicate = NSPredicate(format: "identifier == %@ AND label == %@", "explore.save", "\(word) 저장")
        return app.buttons.matching(predicate).firstMatch
    }

    func text(_ label: String) -> XCUIElement {
        app.staticTexts[label]
    }
}
