import XCTest

@MainActor
final class StudyStatsUITests: XCTestCase {
    func test_sortMenuReordersFiltersAndShowsEmptyGuidance() {
        let stats = launchStats()
        attachScreen(stats.app, name: "stats")
        let sort = openWords(in: stats)
        // 단어 카드만 "정답 n / n회"를 포함
        let firstCard = stats.button(containing: "정답 ")
        XCTAssertEqual(sort.label, "정답률 낮은순")
        XCTAssertTrue(firstCard.waitForLabel(containing: "prepare"))
        attachScreen(stats.app, name: "words")

        sort.tap()
        XCTAssertTrue(stats.option("정답률 높은순").waitForExistence(timeout: 3))
        attachScreen(stats.app, name: "words-menu")
        stats.option("정답률 높은순").tap()
        XCTAssertTrue(sort.waitForLabel("정답률 높은순"))
        XCTAssertTrue(firstCard.waitForLabel(containing: "efficient"))

        select("정답률 낮은순", from: sort, in: stats)
        select("명사만", from: sort, in: stats)
        XCTAssertTrue(sort.waitForLabel("정답률 낮은순 · 명사만"))
        XCTAssertTrue(firstCard.waitForLabel(containing: "moment"))

        select("부사만", from: sort, in: stats)
        XCTAssertTrue(stats.text("아직 학습한 부사가 없습니다").waitForExistence(timeout: 3))
        XCTAssertFalse(firstCard.exists)
        attachScreen(stats.app, name: "words-empty")

        select("전체 품사", from: sort, in: stats)
        XCTAssertTrue(firstCard.waitForLabel(containing: "prepare"))
    }

    func test_wordDetailKeepsSelectedSort() {
        let stats = launchStats()
        let sort = openWords(in: stats)
        select("명사만", from: sort, in: stats)
        XCTAssertTrue(sort.waitForLabel("정답률 낮은순 · 명사만"))
        stats.button(containing: "moment").tap()
        assertDetail(in: stats, texts: ["moment", "순간", "명사", "67%", "정답 2 / 3회"])
        attachScreen(stats.app, name: "word-detail-sheet")
        dismissDetail(in: stats)
        XCTAssertTrue(sort.waitForLabel("정답률 낮은순 · 명사만"))
    }

    func test_allWordsListOpensSameDetailCard() {
        let stats = launchStats()
        _ = openWords(in: stats)
        let journey = stats.button(containing: "journey")
        stats.app.scroll(to: journey)
        journey.tap()
        assertDetail(in: stats, texts: ["journey", "여행", "명사", "78%", "정답 267 / 342회"])
        dismissDetail(in: stats)
        XCTAssertTrue(stats.wordsNavigationBar.waitForExistence(timeout: 5))
    }

    func test_topicSelectionStaysAfterTouchEndsAndLegendSelects() {
        let stats = launchStats()
        // 알림 권한 팝업의 dim·터치 가로채기 방지
        XCUIApplication.dismissSystemAlertIfNeeded()
        // 다음 카드 제목이 보이면 주제 카드 전체가 화면 안에 있음
        stats.app.scroll(to: stats.text("학습 단어의 품사"), maxSwipes: 14)
        press(stats.chartMark("여행", value: "342회, 96%"))
        XCTAssertTrue(stats.text("여행 · 342회 · 전체의 96%").waitForExistence(timeout: 3))
        let business = stats.topic("business")
        business.tap()
        XCTAssertTrue(stats.text("비즈니스 · 5회 · 전체의 1%").waitForExistence(timeout: 3))
        XCTAssertTrue(business.isSelected)
        // 0회 주제도 범례에 남음
        XCTAssertTrue(stats.topic("emotion").label.contains("0회"))
        attachScreen(stats.app, name: "topic-selection")
    }

    func test_partSelectionStaysAfterTouchEnds() {
        let stats = launchStats()
        // 알림 권한 팝업의 dim·터치 가로채기 방지
        XCUIApplication.dismissSystemAlertIfNeeded()
        stats.app.scroll(to: stats.part("unknown"), maxSwipes: 14)
        press(stats.chartMark("명사", value: "2개, 40%"))
        XCTAssertTrue(stats.text("명사 · 2개 · 전체의 40%").waitForExistence(timeout: 3))
        attachScreen(stats.app, name: "part-selection")
    }

    func test_emptyStatsShowsOnlyEmptyGuidance() {
        let stats = launchStats(scenario: "empty")
        XCTAssertTrue(stats.text("첫 학습을 기다리고 있어요").waitForExistence(timeout: 5))
        XCTAssertFalse(stats.text("많이 틀린 단어").exists)
        XCTAssertFalse(stats.button(containing: "누적 학습 단어").exists)
    }

    func test_failedStatsKeepsRetryControl() {
        let stats = launchStats(scenario: "error")
        XCTAssertTrue(stats.retry.waitForExistence(timeout: 5))
        stats.retry.tap()
        XCTAssertTrue(stats.retry.waitForExistence(timeout: 5))
    }

    private func launchStats(scenario: String = "normal") -> StudyStatsScreen {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(ko)", "-AppleLocale", "ko_KR"]
        app.launchEnvironment["STUDY_STATS_UI_TEST"] = scenario
        app.launch()
        let calendar = CalendarScreen(app: app)
        let stats = StudyStatsScreen(app: app)
        // 진입 화면은 캘린더, 학습 통계는 push로 연다
        XCTAssertTrue(calendar.navigationBar.waitForExistence(timeout: 10))
        calendar.stats.tap()
        XCTAssertTrue(stats.navigationBar.waitForExistence(timeout: 10))
        return stats
    }

    private func assertDetail(in stats: StudyStatsScreen, texts: [String]) {
        let card = stats.detailCard
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        for text in texts {
            XCTAssertTrue(card.label.contains(text), "단어 카드에서 \(text) 누락: \(card.label)")
        }
        XCTAssertFalse(stats.text(beginningWith: "주제 ·").exists)
        XCTAssertFalse(stats.text(beginningWith: "최근 학습 ·").exists)
        XCTAssertFalse(stats.detailCloseButton.exists)
    }

    /// 누적 학습 단어 화면을 열고 정렬 버튼 반환
    private func openWords(in stats: StudyStatsScreen) -> XCUIElement {
        let more = stats.wordsMore
        XCTAssertTrue(more.waitForExistence(timeout: 5))
        more.tap()
        XCTAssertTrue(stats.wordsNavigationBar.waitForExistence(timeout: 5))
        return stats.sort
    }

    private func select(_ option: String, from sort: XCUIElement, in stats: StudyStatsScreen) {
        sort.tap()
        XCTAssertTrue(stats.option(option).waitForExistence(timeout: 3))
        stats.option(option).tap()
    }

    /// 짧은 탭은 스크롤 뷰 안 차트 선택 제스처로 인식되지 않아 길게 누른 뒤 뗌
    private func press(_ element: XCUIElement) {
        XCTAssertTrue(element.waitForExistence(timeout: 5))
        element.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(forDuration: 0.5)
    }

    private func dismissDetail(in stats: StudyStatsScreen) {
        let sheet = stats.detailSheet
        sheet.swipeDown()
        XCTAssertTrue(sheet.waitForDisappearance())
    }
}
