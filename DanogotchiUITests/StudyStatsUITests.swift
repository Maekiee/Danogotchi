import XCTest

@MainActor
final class StudyStatsUITests: XCTestCase {
    func test_sortMenuReordersFiltersAndShowsEmptyGuidance() {
        let app = launchStats()
        attachScreen(app, name: "stats")
        let sort = openWords(in: app)
        // 단어 카드만 "정답 n / n회"를 포함
        let firstCard = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "정답 ")).firstMatch
        XCTAssertEqual(sort.label, "정답률 낮은순")
        XCTAssertTrue(firstCard.waitForLabel(containing: "prepare"))
        attachScreen(app, name: "words")

        sort.tap()
        XCTAssertTrue(app.buttons["정답률 높은순"].waitForExistence(timeout: 3))
        attachScreen(app, name: "words-menu")
        app.buttons["정답률 높은순"].tap()
        XCTAssertTrue(sort.waitForLabel("정답률 높은순"))
        XCTAssertTrue(firstCard.waitForLabel(containing: "efficient"))

        select("정답률 낮은순", from: sort, in: app)
        select("명사만", from: sort, in: app)
        XCTAssertTrue(sort.waitForLabel("정답률 낮은순 · 명사만"))
        XCTAssertTrue(firstCard.waitForLabel(containing: "moment"))

        select("부사만", from: sort, in: app)
        XCTAssertTrue(app.staticTexts["아직 학습한 부사가 없습니다"].waitForExistence(timeout: 3))
        XCTAssertFalse(firstCard.exists)
        attachScreen(app, name: "words-empty")

        select("전체 품사", from: sort, in: app)
        XCTAssertTrue(firstCard.waitForLabel(containing: "prepare"))
    }

    func test_wordDetailKeepsSelectedSort() {
        let app = launchStats()
        let sort = openWords(in: app)
        select("명사만", from: sort, in: app)
        XCTAssertTrue(sort.waitForLabel("정답률 낮은순 · 명사만"))
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "moment")).firstMatch.tap()
        assertDetail(in: app, texts: ["moment", "순간", "명사", "67%", "정답 2 / 3회"])
        attachScreen(app, name: "word-detail-sheet")
        dismissDetail(in: app)
        XCTAssertTrue(sort.waitForLabel("정답률 낮은순 · 명사만"))
    }

    func test_allWordsListOpensSameDetailCard() {
        let app = launchStats()
        _ = openWords(in: app)
        let journey = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "journey")).firstMatch
        app.scroll(to: journey)
        journey.tap()
        assertDetail(in: app, texts: ["journey", "여행", "명사", "78%", "정답 267 / 342회"])
        dismissDetail(in: app)
        XCTAssertTrue(app.navigationBars["학습한 단어"].waitForExistence(timeout: 5))
    }

    func test_topicSelectionStaysAfterTouchEndsAndLegendSelects() {
        let app = launchStats()
        // 알림 권한 팝업의 dim·터치 가로채기 방지
        XCUIApplication.dismissSystemAlertIfNeeded()
        // 다음 카드 제목이 보이면 주제 카드 전체가 화면 안에 있음
        app.scroll(to: app.staticTexts["학습 단어의 품사"], maxSwipes: 14)
        press(chartMark("여행", value: "342회, 96%", in: app))
        XCTAssertTrue(app.staticTexts["여행 · 342회 · 전체의 96%"].waitForExistence(timeout: 3))
        let business = app.buttons["studyStats.topics.business"]
        business.tap()
        XCTAssertTrue(app.staticTexts["비즈니스 · 5회 · 전체의 1%"].waitForExistence(timeout: 3))
        XCTAssertTrue(business.isSelected)
        // 0회 주제도 범례에 남음
        XCTAssertTrue(app.buttons["studyStats.topics.emotion"].label.contains("0회"))
        attachScreen(app, name: "topic-selection")
    }

    func test_partSelectionStaysAfterTouchEnds() {
        let app = launchStats()
        // 알림 권한 팝업의 dim·터치 가로채기 방지
        XCUIApplication.dismissSystemAlertIfNeeded()
        app.scroll(to: app.buttons["studyStats.parts.unknown"], maxSwipes: 14)
        press(chartMark("명사", value: "2개, 40%", in: app))
        XCTAssertTrue(app.staticTexts["명사 · 2개 · 전체의 40%"].waitForExistence(timeout: 3))
        attachScreen(app, name: "part-selection")
    }

    func test_emptyStatsShowsOnlyEmptyGuidance() {
        let app = launchStats(scenario: "empty")
        XCTAssertTrue(app.staticTexts["첫 학습을 기다리고 있어요"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["많이 틀린 단어"].exists)
        XCTAssertFalse(app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "누적 학습 단어")).firstMatch.exists)
    }

    func test_failedStatsKeepsRetryControl() {
        let app = launchStats(scenario: "error")
        XCTAssertTrue(app.buttons["다시 시도"].waitForExistence(timeout: 5))
        app.buttons["다시 시도"].tap()
        XCTAssertTrue(app.buttons["다시 시도"].waitForExistence(timeout: 5))
    }

    private func launchStats(scenario: String = "normal") -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(ko)", "-AppleLocale", "ko_KR"]
        app.launchEnvironment["STUDY_STATS_UI_TEST"] = scenario
        app.launch()
        // 진입 화면은 캘린더, 학습 통계는 push로 연다
        XCTAssertTrue(app.navigationBars["캘린더"].waitForExistence(timeout: 10))
        app.buttons["calendar.stats"].tap()
        XCTAssertTrue(app.navigationBars["학습 통계"].waitForExistence(timeout: 10))
        return app
    }

    private func assertDetail(in app: XCUIApplication, texts: [String]) {
        let card = app.element("studyStats.detailCard")
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        for text in texts {
            XCTAssertTrue(card.label.contains(text), "단어 카드에서 \(text) 누락: \(card.label)")
        }
        XCTAssertFalse(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "주제 ·")).firstMatch.exists)
        XCTAssertFalse(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "최근 학습 ·")).firstMatch.exists)
        XCTAssertFalse(app.buttons["닫기"].exists)
    }

    /// 누적 학습 단어 화면을 열고 정렬 버튼 반환
    private func openWords(in app: XCUIApplication) -> XCUIElement {
        let more = app.buttons["누적 학습 단어 더보기"]
        XCTAssertTrue(more.waitForExistence(timeout: 5))
        more.tap()
        XCTAssertTrue(app.navigationBars["학습한 단어"].waitForExistence(timeout: 5))
        return app.buttons["studyStats.sort"]
    }

    private func select(_ option: String, from sort: XCUIElement, in app: XCUIApplication) {
        sort.tap()
        XCTAssertTrue(app.buttons[option].waitForExistence(timeout: 3))
        app.buttons[option].tap()
    }

    private func chartMark(_ label: String, value: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any)
            .matching(NSPredicate(format: "label == %@ AND value == %@", label, value))
            .firstMatch
    }

    /// 짧은 탭은 스크롤 뷰 안 차트 선택 제스처로 인식되지 않아 길게 누른 뒤 뗌
    private func press(_ element: XCUIElement) {
        XCTAssertTrue(element.waitForExistence(timeout: 5))
        element.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(forDuration: 0.5)
    }

    private func dismissDetail(in app: XCUIApplication) {
        let sheet = app.scrollViews["studyStats.wordDetail"]
        sheet.swipeDown()
        XCTAssertTrue(sheet.waitForDisappearance())
    }
}
