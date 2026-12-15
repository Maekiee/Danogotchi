import XCTest

/// 단어 추가·수정 화면
@MainActor
struct AddVocabScreen {
    let app: XCUIApplication

    var addNavigationBar: XCUIElement { app.navigationBars["Add a word"] }
    var editNavigationBar: XCUIElement { app.navigationBars["Edit a word"] }
    var save: XCUIElement { app.buttons["addVocab.save"] }
    var word: XCUIElement { app.textFields["addVocab.word"] }
    var meaning: XCUIElement { app.textFields["addVocab.meaning"] }
    var partOfSpeech: XCUIElement { app.segmentedControls["addVocab.partOfSpeech"] }
    var keyboard: XCUIElement { app.keyboards.firstMatch }
    var back: XCUIElement { app.navigationBars.buttons.element(boundBy: 0) }
}
