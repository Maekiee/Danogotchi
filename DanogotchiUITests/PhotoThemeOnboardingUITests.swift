import XCTest

/// 온보딩 테마 화면 → 내 사진 모달 흐름. 사진첩은 별도 프로세스지만 시뮬레이터 기본 사진을 골라 저장까지 본다.
@MainActor
final class PhotoThemeOnboardingUITests: XCTestCase {
    func test_myPhotoOpensModalAndAutoPresentsPickerOnce() {
        let app = launchToSearchTheme()
        let photoTheme = PhotoThemeScreen(app: app)
        SearchThemeScreen(app: app).myPhotoByLabel.tap()

        // 모달 전환이 끝난 뒤 사진첩이 자동으로 떠야 한다
        dismissPicker(in: photoTheme)
        XCTAssertTrue(photoTheme.navigationBar.exists)
        XCTAssertTrue(photoTheme.guide.exists)
        XCTAssertFalse(photoTheme.confirm.isEnabled)

        // 취소 후 다시 나타나도 자동으로 열지 않는다
        Thread.sleep(forTimeInterval: 2)
        XCTAssertFalse(photoTheme.pickerDismiss.exists)
    }

    func test_closeReturnsToSearchTheme() {
        let app = launchToSearchTheme()
        let searchTheme = SearchThemeScreen(app: app)
        let photoTheme = PhotoThemeScreen(app: app)
        searchTheme.myPhotoByLabel.tap()
        dismissPicker(in: photoTheme)

        photoTheme.close.tap()

        XCTAssertTrue(photoTheme.navigationBar.waitForDisappearance())
        XCTAssertTrue(searchTheme.myPhotoByLabel.isHittable)
    }

    func test_pickerButtonReopensPicker() {
        let app = launchToSearchTheme()
        let photoTheme = PhotoThemeScreen(app: app)
        SearchThemeScreen(app: app).myPhotoByLabel.tap()
        dismissPicker(in: photoTheme)

        photoTheme.openPicker.tap()

        dismissPicker(in: photoTheme)
        XCTAssertTrue(photoTheme.navigationBar.exists)
    }

    func test_pickingPhotoAndConfirmingSavesThemeAndContinues() {
        let app = launchToSearchTheme()
        let photoTheme = PhotoThemeScreen(app: app)
        SearchThemeScreen(app: app).myPhotoByLabel.tap()

        // 사진첩은 별도 프로세스라 느린 CI 러너에서 10초를 넘기므로 30초까지 기다린다
        let photo = photoTheme.firstPickerPhoto
        XCTAssertTrue(photo.waitForExistence(timeout: 30), "사진첩에 사진이 없다")
        // 별도 프로세스 화면이라 isHittable이 늘 false다 — 좌표로 누른다
        photo.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()

        let confirm = photoTheme.confirm
        XCTAssertTrue(confirm.waitForEnabled(true, timeout: 30), "사진을 고른 뒤 지정 버튼이 켜지지 않았다")
        confirm.tap()

        // 저장 후 모달이 닫히고 온보딩이 알 선택으로 이어진다
        XCTAssertTrue(EggSelectionScreen(app: app).title.waitForExistence(timeout: 30), "저장 후 알 선택 화면으로 넘어가지 않았다")
    }

    // MARK: - Helpers

    /// 첫 설치 상태로 실행해 관심사 선택을 지나 테마 검색 화면까지 간다
    private func launchToSearchTheme() -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        // 시스템 버튼 문구(취소·닫기)를 한국어로 고정
        app.launchArguments = ["-uiTestingReset", "-AppleLanguages", "(ko)", "-AppleLocale", "ko_KR"]
        app.launch()
        XCUIApplication.dismissSystemAlertIfNeeded()

        let interest = OnboardingInterestScreen(app: app)
        let firstTopic = interest.firstTopic
        XCTAssertTrue(firstTopic.waitForExistence(timeout: 5))
        firstTopic.tap()
        interest.nextByLabel.tap()

        XCTAssertTrue(SearchThemeScreen(app: app).myPhotoByLabel.waitForExistence(timeout: 5))
        return app
    }

    private func dismissPicker(in photoTheme: PhotoThemeScreen, file: StaticString = #filePath, line: UInt = #line) {
        let button = photoTheme.pickerDismiss
        XCTAssertTrue(button.waitForExistence(timeout: 5), "사진첩이 열리지 않았다", file: file, line: line)
        button.tap()
        XCTAssertTrue(button.waitForDisappearance(), file: file, line: line)
    }
}
