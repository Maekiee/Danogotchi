import XCTest

/// 나의 단어장에서 단어 추가 → 수정 → 삭제가 목록에 반영되는 흐름
@MainActor
final class VocabBookEditUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func test_addEditAndDeleteWordInMyBook() {
        let app = XCUIApplication.launchMainFlow()
        let detail = VocabBookDetailScreen(app: app)
        let addVocab = AddVocabScreen(app: app)
        ExploreVocabScreen(app: app).library.tap()
        let myBook = LibraryScreen(app: app).book("myBook")
        XCTAssertTrue(myBook.waitForExistence(timeout: 5))
        myBook.tap()
        let emptyGuide = detail.emptyGuide
        XCTAssertTrue(emptyGuide.waitForExistence(timeout: 5))

        // 추가
        detail.add.tap()
        XCTAssertTrue(addVocab.addNavigationBar.waitForExistence(timeout: 5))
        let save = addVocab.save
        XCTAssertFalse(save.isEnabled)
        let word = addVocab.word
        word.tap()
        word.typeText("apple")
        XCTAssertFalse(save.isEnabled)
        let meaning = addVocab.meaning
        meaning.tap()
        meaning.typeText("red fruit")
        addVocab.partOfSpeech.buttons["Noun"].tap()
        XCTAssertTrue(save.waitForEnabled(true))
        save.tap()
        // 저장 뒤 폼이 비워져 placeholder가 보이고 버튼이 다시 잠긴다
        XCTAssertTrue(word.waitForValue("단어"))
        XCTAssertTrue(save.waitForEnabled(false))

        addVocab.back.tap()
        let cell = detail.cell("apple")
        XCTAssertTrue(cell.waitForExistence(timeout: 5))
        XCTAssertTrue(detail.text("red fruit").exists)
        XCTAssertTrue(detail.text("Noun").exists)

        // 수정
        detail.more("apple").tap()
        let sheet = detail.actionSheet
        XCTAssertTrue(sheet.waitForExistence(timeout: 3))
        sheet.buttons["수정하기"].tap()
        XCTAssertTrue(addVocab.editNavigationBar.waitForExistence(timeout: 5))
        XCTAssertEqual(addVocab.word.value as? String, "apple")
        let editing = addVocab.meaning
        XCTAssertEqual(editing.value as? String, "red fruit")
        // 글자가 짧아 가운데를 눌러도 커서는 문장 끝에 놓인다
        editing.tap()
        XCTAssertTrue(addVocab.keyboard.waitForExistence(timeout: 3))
        editing.typeText(" (fruit)")
        addVocab.save.tap()
        XCTAssertTrue(cell.waitForExistence(timeout: 5))
        XCTAssertTrue(detail.text("red fruit (fruit)").waitForExistence(timeout: 5))

        // 삭제
        detail.more("apple").tap()
        XCTAssertTrue(sheet.waitForExistence(timeout: 3))
        sheet.buttons["지우기"].tap()
        XCTAssertTrue(cell.waitForDisappearance())
        XCTAssertTrue(emptyGuide.waitForExistence(timeout: 5))
    }
}
