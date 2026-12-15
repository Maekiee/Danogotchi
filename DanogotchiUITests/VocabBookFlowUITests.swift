import XCTest

/// 탐색·상세 화면의 단어 저장과 학습중 단어장 켜고 끄기가 탐색·라이브러리·상세 화면에 반영되는 흐름
@MainActor
final class VocabBookFlowUITests: XCTestCase {
    private let saved = "저장됨"
    private let unsaved = "저장 안 됨"
    private let learning = "학습중"

    func test_saveToggleReflectsInMyBook() throws {
        let app = launchToExplore()
        let explore = ExploreVocabScreen(app: app)
        let library = LibraryScreen(app: app)
        let detail = VocabBookDetailScreen(app: app)
        let word = try visibleWord(in: app)
        let save = explore.saveButton(for: word)
        XCTAssertEqual(save.value as? String, unsaved)

        save.tap()
        XCTAssertTrue(save.waitForValue(saved))

        // 저장한 단어가 나의 단어장에 담긴다
        openMyBook(in: app)
        XCTAssertTrue(detail.text(word).waitForExistence(timeout: 5))
        goBack(in: app)
        library.close.tap()

        // 해제하면 나의 단어장이 다시 빈다
        XCTAssertTrue(save.waitForValue(saved))
        save.tap()
        XCTAssertTrue(save.waitForValue(unsaved))
        openMyBook(in: app)
        let emptyGuide = detail.emptyGuide
        XCTAssertTrue(emptyGuide.waitForExistence(timeout: 5))
        XCTAssertFalse(detail.text(word).exists)
    }

    func test_learningSeveralBooksAndTogglingOffRefreshesLibraryAndExplore() throws {
        let app = launchToExplore()
        let explore = ExploreVocabScreen(app: app)
        let library = LibraryScreen(app: app)
        let detail = VocabBookDetailScreen(app: app)
        let word = try visibleWord(in: app)
        let save = explore.saveButton(for: word)
        save.tap()
        XCTAssertTrue(save.waitForValue(saved))

        explore.library.tap()
        let travel = library.book("travel_A1")
        let myBook = library.book("myBook")
        XCTAssertTrue(travel.waitForValue(learning))
        XCTAssertNotEqual(myBook.value as? String, learning)

        // 나의 단어장도 학습중으로 둔다 — 여행은 그대로 학습중
        myBook.tap()
        let start = detail.startLearning
        XCTAssertTrue(start.waitForExistence(timeout: 5))
        start.tap()
        XCTAssertTrue(detail.learning.waitForExistence(timeout: 5))
        goBack(in: app)
        XCTAssertTrue(myBook.waitForValue(learning))
        XCTAssertEqual(travel.value as? String, learning)

        // 여행 학습중을 해제한다
        travel.tap()
        let learningButton = detail.learning
        XCTAssertTrue(learningButton.waitForExistence(timeout: 5))
        learningButton.tap()
        XCTAssertTrue(detail.startLearning.waitForExistence(timeout: 5))
        goBack(in: app)
        XCTAssertTrue(myBook.waitForValue(learning))
        XCTAssertNotEqual(travel.value as? String, learning)

        // 탐색 화면에는 나의 단어장 단어만 남아 저장 버튼이 사라진다
        library.close.tap()
        XCTAssertTrue(explore.text(word).waitForExistence(timeout: 5))
        XCTAssertTrue(explore.saveButtons.firstMatch.waitForDisappearance())
    }

    func test_saveToggleInBookDetailReflectsInMyBook() {
        let app = launchToExplore()
        let library = LibraryScreen(app: app)
        let detail = VocabBookDetailScreen(app: app)
        ExploreVocabScreen(app: app).library.tap()
        let travel = library.book("travel_A1")
        XCTAssertTrue(travel.waitForExistence(timeout: 5))
        travel.tap()

        let save = detail.save("travel1")
        XCTAssertTrue(save.waitForExistence(timeout: 5))
        XCTAssertEqual(save.value as? String, unsaved)
        save.tap()
        XCTAssertTrue(save.waitForValue(saved))
        goBack(in: app)

        // 상세 화면에서 저장한 단어도 나의 단어장에 담긴다
        library.book("myBook").tap()
        XCTAssertTrue(detail.cell("travel1").waitForExistence(timeout: 5))
    }

    // MARK: - Helpers

    /// 첫 설치 상태에서 온보딩을 건너뛰고 여행 단어장을 학습 중인 탐색 화면으로 실행한다
    private func launchToExplore() -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestingReset", "-uiTestingMainFlow", "-AppleLanguages", "(ko)", "-AppleLocale", "ko_KR"]
        app.launch()
        XCUIApplication.dismissSystemAlertIfNeeded()
        XCTAssertTrue(ExploreVocabScreen(app: app).library.waitForExistence(timeout: 10))
        return app
    }

    /// 루프용 복제 카드가 있어 화면에 보이는 저장 버튼의 단어를 고른다
    private func visibleWord(in app: XCUIApplication) throws -> String {
        let buttons = ExploreVocabScreen(app: app).saveButtons
        XCTAssertTrue(buttons.firstMatch.waitForExistence(timeout: 5))
        let visible = try XCTUnwrap(buttons.allElementsBoundByIndex.first { $0.isHittable })
        return String(visible.label.dropLast(" 저장".count))
    }

    private func openMyBook(in app: XCUIApplication) {
        ExploreVocabScreen(app: app).library.tap()
        let myBook = LibraryScreen(app: app).book("myBook")
        XCTAssertTrue(myBook.waitForExistence(timeout: 5))
        myBook.tap()
        XCTAssertTrue(VocabBookDetailScreen(app: app).startLearning.waitForExistence(timeout: 5))
    }

    private func goBack(in app: XCUIApplication) {
        VocabBookDetailScreen(app: app).back.tap()
        XCTAssertTrue(LibraryScreen(app: app).close.waitForExistence(timeout: 5))
    }
}
