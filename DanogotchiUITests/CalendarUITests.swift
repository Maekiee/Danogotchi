import XCTest

/// CALENDAR_UI_TEST 예시 기록: 기준 2026-11-03(화), 8/10 1개, 10/15 5개, 10/20 15개, 10/22 25개, 10/27 45개, 10/29 61개, 11/1 2개, 11/2 1개
@MainActor
final class CalendarUITests: XCTestCase {
    func test_opensOnTodayAndDateTapShowsDailyWordsAndDetail() {
        let calendar = launchCalendar()
        let app = calendar.app
        XCTAssertTrue(calendar.text("오늘은 아직 학습 기록이 없어요").waitForExistence(timeout: 5))
        XCTAssertTrue(calendar.month.label.contains("2026년 11월"))
        XCTAssertTrue(calendar.summary("연속 학습 2일").exists)
        XCTAssertTrue(calendar.summary("총 학습일 8일").exists)
        let heatmap = calendar.heatmap
        XCTAssertEqual(heatmap.value as? String, "8일 학습, 가장 많이 학습한 날 10월 29일 61개")
        XCTAssertFalse(calendar.nextMonth.isEnabled)
        XCTAssertFalse(calendar.today.isEnabled)
        attachScreen(app, name: "calendar-today")

        calendar.previousMonth.tap()
        let day = calendar.day("10월 15일 목요일, 학습 단어 5개")
        XCTAssertTrue(day.waitForExistence(timeout: 5))
        XCTAssertTrue(calendar.today.isEnabled)
        day.tap()
        XCTAssertTrue(calendar.text("10월 15일 (목)").waitForExistence(timeout: 5))
        XCTAssertTrue(calendar.text("단어 5개 · 정답률 60% · 퀴즈 1회").exists)
        attachScreen(app, name: "calendar-selected-day")

        let journey = calendar.word(containing: "journey")
        app.scroll(to: journey)
        journey.tap()
        let card = calendar.detailCard
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        for text in ["journey", "여행", "명사", "이날 정답 2 / 2회", "100%"] {
            XCTAssertTrue(card.label.contains(text), "단어 카드에서 \(text) 누락: \(card.label)")
        }
        attachScreen(app, name: "calendar-word-detail")
    }

    func test_monthSheetPicksPastMonthAndStopsAtOldestYear() {
        let calendar = launchCalendar()
        let month = calendar.month
        XCTAssertTrue(month.waitForExistence(timeout: 5))
        month.tap()
        XCTAssertTrue(calendar.monthSheetTitle.waitForExistence(timeout: 5))
        calendar.monthWheel.adjust(toPickerWheelValue: "9월")
        attachScreen(calendar.app, name: "calendar-month-sheet")
        calendar.monthSheetConfirm.tap()
        XCTAssertTrue(calendar.text("이 달에는 학습 기록이 없어요").waitForExistence(timeout: 5))
        XCTAssertTrue(month.label.contains("2026년 9월"))

        // 연도 휠은 현재 연도 포함 5개(2022~2026), 가장 이른 달에서는 ‹ 비활성
        month.tap()
        calendar.yearWheel.adjust(toPickerWheelValue: "2022")
        calendar.monthWheel.adjust(toPickerWheelValue: "1월")
        calendar.monthSheetConfirm.tap()
        XCTAssertTrue(month.waitForLabel("2022년 1월") || month.label.contains("2022년 1월"))
        XCTAssertTrue(calendar.previousMonth.waitForEnabled(false))

        // 취소는 달을 바꾸지 않는다
        month.tap()
        calendar.yearWheel.adjust(toPickerWheelValue: "2025")
        calendar.monthSheetCancel.tap()
        XCTAssertTrue(calendar.monthSheetTitle.waitForDisappearance())
        XCTAssertTrue(month.label.contains("2022년 1월"))
        calendar.today.tap()
        XCTAssertTrue(calendar.text("오늘은 아직 학습 기록이 없어요").waitForExistence(timeout: 5))
    }

    func test_swipeMovesMonthButNotIntoFuture() {
        let calendar = launchCalendar()
        let november = calendar.day("11월 2일 월요일, 학습 단어 1개")
        XCTAssertTrue(november.waitForExistence(timeout: 5))
        drag(november, by: 160)
        XCTAssertTrue(calendar.day("10월 15일 목요일, 학습 단어 5개").waitForExistence(timeout: 5))
        XCTAssertTrue(waitForMonth("2026년 10월", in: calendar))
        drag(calendar.day("10월 15일 목요일, 학습 단어 5개"), by: -160)
        XCTAssertTrue(november.waitForExistence(timeout: 5))
        // 화면 밖으로 끌지 않도록 가운데 열(오늘)에서 시작
        drag(calendar.day("11월 3일 화요일, 학습 안 함"), by: -160)
        XCTAssertTrue(waitForMonth("2026년 11월", in: calendar))
        XCTAssertFalse(calendar.nextMonth.isEnabled)
    }

    func test_emptyStateKeepsStatsButtonAndMovesToPastMonths() {
        let calendar = launchCalendar(scenario: "empty")
        XCTAssertTrue(calendar.text("학습을 시작하면 잔디와 달력이 채워져요").waitForExistence(timeout: 5))
        XCTAssertTrue(calendar.summary("연속 학습 0일").exists)
        XCTAssertFalse(calendar.today.isEnabled)
        XCTAssertFalse(calendar.text("날짜를 누르면 그날 학습한 단어를 볼 수 있어요").exists)
        attachScreen(calendar.app, name: "calendar-empty")

        // 기록이 없어도 과거 달로 이동하고 오늘로 돌아온다
        calendar.previousMonth.tap()
        XCTAssertTrue(waitForMonth("2026년 10월", in: calendar))
        XCTAssertTrue(calendar.today.waitForEnabled(true))
        calendar.today.tap()
        XCTAssertTrue(calendar.month.label.contains("2026년 11월"))

        calendar.stats.tap()
        XCTAssertTrue(StudyStatsScreen(app: calendar.app).navigationBar.waitForExistence(timeout: 10))
    }

    func test_failureShowsRetryAndKeepsStatsButton() {
        let calendar = launchCalendar(scenario: "error")
        let retry = calendar.retry
        XCTAssertTrue(retry.waitForExistence(timeout: 5))
        XCTAssertFalse(calendar.heatmap.exists)
        attachScreen(calendar.app, name: "calendar-error")
        retry.tap()
        XCTAssertTrue(retry.waitForExistence(timeout: 5))
        calendar.stats.tap()
        XCTAssertTrue(StudyStatsScreen(app: calendar.app).navigationBar.waitForExistence(timeout: 10))
    }

    /// 탐색 화면의 차트 아이콘으로 고정 기록 캘린더 진입
    private func launchCalendar(scenario: String = "normal") -> CalendarScreen {
        continueAfterFailure = false
        let app = XCUIApplication.launchFresh(seed: "-uiTestingMainFlow", environment: ["CALENDAR_UI_TEST": scenario])
        let explore = ExploreVocabScreen(app: app)
        let calendar = CalendarScreen(app: app)
        XCTAssertTrue(explore.studyStats.waitForExistence(timeout: 10))
        explore.studyStats.tap()
        XCTAssertTrue(calendar.navigationBar.waitForExistence(timeout: 10))
        return calendar
    }

    /// 스와이프·‹ ›는 한 틱 뒤 애니메이션과 함께 달이 바뀌어 라벨을 기다린다
    private func waitForMonth(_ text: String, in calendar: CalendarScreen) -> Bool {
        calendar.month.waitForLabel(containing: text)
    }

    /// 셀이 작아 swipeLeft/Right 거리가 짧을 수 있어 좌표로 빠르게 가로 플릭(페이징은 속도로 넘어감)
    private func drag(_ element: XCUIElement, by offset: CGFloat) {
        let start = element.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: offset, dy: 0)),
                    withVelocity: .fast, thenHoldForDuration: 0)
    }
}
