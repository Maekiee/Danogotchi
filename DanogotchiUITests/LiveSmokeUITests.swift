import XCTest

/// 실제 서버(Unsplash·Firestore)까지 타는 스모크 테스트. 값은 바뀌므로 형태만 본다
/// 실행: TEST_RUNNER_LIVE_TESTS=1 xcodebuild … test -only-testing:DanogotchiUITests/LiveSmokeUITests
@MainActor
final class LiveSmokeUITests: XCTestCase {
    override func setUpWithError() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["LIVE_TESTS"] == "1", "LIVE_TESTS=1일 때만 실제 서버를 호출한다")
        continueAfterFailure = false
    }

    func test_live_onboardingWithRealThemeAndServerVocabsReachesQuiz() {
        let app = XCUIApplication.launchFresh(seed: "-uiTestingLiveNetwork")
        let interest = OnboardingInterestScreen(app: app)
        let searchTheme = SearchThemeScreen(app: app)
        let egg = EggSelectionScreen(app: app)
        let petName = OnboardingPetNameScreen(app: app)
        let explore = ExploreVocabScreen(app: app)
        XCTAssertTrue(interest.title.waitForExistence(timeout: 10))
        interest.cell("travel").tap()
        let next = interest.next
        XCTAssertTrue(next.waitForEnabled(true))
        next.tap()

        // Unsplash 실제 검색 결과를 골라 실제 이미지를 내려받아 저장한다
        let photo = searchTheme.firstResult
        XCTAssertTrue(photo.waitForExistence(timeout: 15), "Unsplash 검색 결과가 오지 않았다")
        photo.tap()
        let submit = searchTheme.submit
        XCTAssertTrue(submit.waitForHittable())
        submit.tap()

        XCTAssertTrue(egg.title.waitForExistence(timeout: 30), "테마 이미지 저장 실패")
        egg.cell(0).tap()
        egg.next.tap()
        let field = petName.field
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText("live")
        petName.done.tap()

        // Firestore에서 받은 단어 카드로 학습을 시작한다
        XCTAssertTrue(explore.library.waitForExistence(timeout: 20))
        XCUIApplication.dismissSystemAlertIfNeeded()
        XCTAssertTrue(explore.firstSave.waitForExistence(timeout: 20), "서버 단어가 오지 않았다")
        explore.startLearning.tap()
        let progress = QuizScreen(app: app).progress
        XCTAssertTrue(progress.waitForExistence(timeout: 10))
        XCTAssertTrue(progress.label.hasPrefix("1 / "), progress.label)
    }
}
