import XCTest

/// 관심사 → 테마 → 알 → 이름 → 메인. 테마 검색은 기본 빈 결과, -uiTestingThemeResults면 고정 사진으로 대체된다
@MainActor
final class OnboardingFlowUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func test_interestSelectionEnablesNextAndOpensThemeSearch() {
        let app = XCUIApplication.launchFresh()
        let interest = OnboardingInterestScreen(app: app)
        let searchTheme = SearchThemeScreen(app: app)
        XCTAssertTrue(interest.title.waitForExistence(timeout: 5))
        let next = interest.next
        XCTAssertFalse(next.isEnabled)

        interest.cell("travel").tap()
        XCTAssertTrue(next.waitForEnabled(true))
        // 다른 카드를 고르면 선택이 옮겨간다 — 선택 표시는 색이라 다음 버튼 상태만 본다
        interest.cell("life").tap()
        XCTAssertTrue(next.isEnabled)
        next.tap()

        XCTAssertTrue(searchTheme.title.waitForExistence(timeout: 5))
        XCTAssertTrue(searchTheme.myPhoto.exists)
        // 이미지를 고르기 전에는 시작 버튼이 숨어 있다
        XCTAssertFalse(searchTheme.submit.isHittable)
    }

    func test_eggAndNameScreensFinishOnboardingIntoMain() {
        // 테마까지 고른 상태라 알 선택이 첫 화면이다
        let app = XCUIApplication.launchFresh(seed: "-uiTestingThemeSelected")
        let egg = EggSelectionScreen(app: app)
        let petName = OnboardingPetNameScreen(app: app)
        XCTAssertTrue(egg.title.waitForExistence(timeout: 5))
        let next = egg.next
        XCTAssertFalse(next.isEnabled)

        egg.cell(1).tap()   // 준비중 칸은 선택되지 않는다
        XCTAssertFalse(next.isEnabled)
        egg.cell(0).tap()
        XCTAssertTrue(next.waitForEnabled(true))
        next.tap()

        XCTAssertTrue(petName.title.waitForExistence(timeout: 5))
        let field = petName.field
        let done = petName.done
        let error = petName.error
        XCTAssertFalse(done.isEnabled)

        field.tap()
        field.typeText("abcdefghijk")   // 11자 — 상한 초과
        XCTAssertTrue(error.waitForLabel("이름은 10자까지 지을 수 있어요"))
        XCTAssertFalse(done.isEnabled)

        field.typeText(XCUIKeyboardKey.delete.rawValue)   // 10자
        XCTAssertTrue(done.waitForEnabled(true))
        XCTAssertFalse(error.exists && !error.label.isEmpty)
        done.tap()

        XCTAssertTrue(ExploreVocabScreen(app: app).library.waitForExistence(timeout: 10))
    }

    func test_themeSearchSelectAndSubmitContinuesToEggSelection() {
        let searchTheme = launchToThemeSearchWithResults()
        // 첫 조회는 기본 검색어(library) 결과다
        XCTAssertTrue(searchTheme.cell("library-1-0").waitForExistence(timeout: 5))

        // 검색어를 바꾸면 그 검색어로 다시 조회한다
        let field = searchTheme.searchField
        field.tap()
        field.typeText("ocean\n")
        let photo = searchTheme.cell("ocean-1-0")
        XCTAssertTrue(photo.waitForExistence(timeout: 5))
        XCTAssertFalse(searchTheme.cell("library-1-0").exists)

        let submit = searchTheme.submit
        XCTAssertFalse(submit.isHittable)
        photo.tap()
        XCTAssertTrue(submit.waitForHittable())
        submit.tap()

        // 이미지를 내려받아 저장한 뒤 알 선택으로 넘어간다
        XCTAssertTrue(EggSelectionScreen(app: searchTheme.app).title.waitForExistence(timeout: 10))
    }

    func test_scrollingThemeResultsLoadsNextPage() {
        let searchTheme = launchToThemeSearchWithResults()
        XCTAssertTrue(searchTheme.cell("library-1-0").waitForExistence(timeout: 5))
        let nextPagePhoto = searchTheme.cell("library-2-0")
        XCTAssertFalse(nextPagePhoto.exists)

        for _ in 0..<6 where !nextPagePhoto.exists {
            searchTheme.results.swipeUp()
        }
        XCTAssertTrue(nextPagePhoto.waitForExistence(timeout: 5))
    }

    /// 관심사를 골라 테마 검색 화면까지 간다. 테마 검색은 고정 사진 2페이지를 돌려준다
    private func launchToThemeSearchWithResults() -> SearchThemeScreen {
        let app = XCUIApplication.launchFresh(seed: "-uiTestingThemeResults")
        let interest = OnboardingInterestScreen(app: app)
        let searchTheme = SearchThemeScreen(app: app)
        XCTAssertTrue(interest.title.waitForExistence(timeout: 5))
        interest.cell("travel").tap()
        let next = interest.next
        XCTAssertTrue(next.waitForEnabled(true))
        next.tap()
        XCTAssertTrue(searchTheme.title.waitForExistence(timeout: 5))
        return searchTheme
    }
}
