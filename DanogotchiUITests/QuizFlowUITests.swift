import XCTest

/// 학습하기 → 20문제 → 완료 화면 → 계속/끝내기·오답 다시 풀기, 중단 확인과 저장 실패 재시도 알림
@MainActor
final class QuizFlowUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func test_closeAsksConfirmationAndOnlyConfirmLeavesQuiz() {
        let app = XCUIApplication.launchMainFlow()
        app.buttons["explore.startLearning"].tap()
        let progress = app.staticTexts["quiz.progressTitle"]
        XCTAssertTrue(progress.waitForExistence(timeout: 5))
        XCTAssertEqual(progress.label, "1 / 20")
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "quiz.choice.")).count, 4)

        app.buttons["quiz.close"].tap()
        let alert = app.alerts["학습 중단"]
        XCTAssertTrue(alert.waitForExistence(timeout: 3))
        alert.buttons["취소"].tap()
        XCTAssertTrue(alert.waitForDisappearance())
        XCTAssertTrue(progress.exists)

        app.buttons["quiz.close"].tap()
        XCTAssertTrue(alert.waitForExistence(timeout: 3))
        alert.buttons["확인"].tap()
        XCTAssertTrue(app.buttons["explore.library"].waitForExistence(timeout: 5))
        XCTAssertTrue(progress.waitForDisappearance())
    }

    func test_finishingQuizShowsResultAndContinueRestartsBeforeEnding() {
        let app = XCUIApplication.launchMainFlow()
        app.buttons["explore.startLearning"].tap()
        answerAllQuestions(app)

        let title = app.staticTexts["completeQuiz.title"]
        XCTAssertEqual(title.label, "학습 완료!")
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label MATCHES %@", "^[0-9]+ / 20$")).firstMatch.exists)
        let primary = app.buttons["completeQuiz.primary"]
        XCTAssertEqual(primary.label, "계속 학습하기")
        // 보조 버튼은 오답 유무에 따라 다르지만, 보이는 "학습 끝내기"는 항상 하나다
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "label == %@", "학습 끝내기")).count, 1)

        primary.tap()
        let progress = app.staticTexts["quiz.progressTitle"]
        XCTAssertTrue(progress.waitForExistence(timeout: 5))
        XCTAssertEqual(progress.label, "1 / 20")
        answerAllQuestions(app)

        app.buttons.matching(NSPredicate(format: "label == %@", "학습 끝내기")).firstMatch.tap()
        XCTAssertTrue(app.buttons["explore.library"].waitForExistence(timeout: 5))
        XCTAssertFalse(title.exists)
    }

    func test_wrongAnswersOfferRetryOfIncorrectWords() throws {
        let app = XCUIApplication.launchMainFlow()
        app.buttons["explore.startLearning"].tap()
        XCTAssertTrue(app.staticTexts["quiz.progressTitle"].waitForExistence(timeout: 5))
        for index in 0..<20 {
            try answerCurrentQuestion(app, correctly: index >= 3)
        }

        XCTAssertTrue(app.staticTexts["completeQuiz.title"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["17 / 20"].exists)
        let retry = app.buttons["completeQuiz.secondary"]
        XCTAssertEqual(retry.label, "틀린 문제 다시 풀기")
        retry.tap()

        // 틀린 3문제만 다시 출제된다
        let progress = app.staticTexts["quiz.progressTitle"]
        XCTAssertTrue(progress.waitForExistence(timeout: 5))
        XCTAssertEqual(progress.label, "1 / 3")
    }

    func test_saveFailureShowsRetryAndRetryContinues() {
        let app = XCUIApplication.launchMainFlow(["-uiTestingQuizSaveFailsOnce"])
        app.buttons["explore.startLearning"].tap()
        let progress = app.staticTexts["quiz.progressTitle"]
        XCTAssertTrue(progress.waitForExistence(timeout: 5))

        let choice = app.buttons["quiz.choice.0"]
        XCTAssertTrue(choice.waitForEnabled(true, timeout: 5))
        choice.tap()
        let alert = app.alerts["저장 실패"]
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        alert.buttons["재시도"].tap()

        // 다시 저장되면 다음 문제로 넘어간다
        XCTAssertTrue(alert.waitForDisappearance())
        XCTAssertTrue(progress.waitForLabel("2 / 20"))
    }

    /// 고정 단어는 "travelN"·"… 뜻 N" 형태라 문제와 끝 숫자가 같은 보기가 정답이다
    private func answerCurrentQuestion(_ app: XCUIApplication, correctly: Bool) throws {
        let progress = app.staticTexts["quiz.progressTitle"]
        let title = app.staticTexts["completeQuiz.title"]
        let choices = (0..<4).map { app.buttons["quiz.choice.\($0)"] }
        XCTAssertTrue(choices[0].waitForEnabled(true, timeout: 5))

        let number = trailingNumber(app.staticTexts["quiz.question"].label)
        let target = try XCTUnwrap(choices.first { (trailingNumber($0.label) == number) == correctly })
        let before = progress.label
        target.tap()
        // 1초 뒤 다음 문제로 넘어가거나, 마지막이면 완료 화면이 뜬다
        let moved = NSPredicate { _, _ in title.exists || (progress.exists && progress.label != before) }
        _ = XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: moved, object: nil)], timeout: 5)
    }

    private func trailingNumber(_ text: String) -> String {
        String(text.reversed().prefix { $0.isNumber }.reversed())
    }

    /// 첫 보기만 눌러 끝까지 간다 — 정답 여부는 결과 화면이 처리하므로 보지 않는다
    private func answerAllQuestions(_ app: XCUIApplication) {
        let progress = app.staticTexts["quiz.progressTitle"]
        let title = app.staticTexts["completeQuiz.title"]
        let choice = app.buttons["quiz.choice.0"]
        for _ in 0..<25 {
            if title.exists || !progress.exists { break }
            XCTAssertTrue(choice.waitForEnabled(true, timeout: 5))
            let before = progress.label
            choice.tap()
            // 1초 뒤 다음 문제로 넘어가거나, 마지막이면 완료 화면이 뜬다
            let moved = NSPredicate { _, _ in title.exists || (progress.exists && progress.label != before) }
            _ = XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: moved, object: nil)], timeout: 5)
        }
        XCTAssertTrue(title.waitForExistence(timeout: 5))
    }
}
