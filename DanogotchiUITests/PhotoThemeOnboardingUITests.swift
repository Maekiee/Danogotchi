import XCTest

/// 온보딩 테마 화면 → 내 사진 모달 흐름. 사진첩은 별도 프로세스지만 시뮬레이터 기본 사진을 골라 저장까지 본다.
@MainActor
final class PhotoThemeOnboardingUITests: XCTestCase {
    private let photoTitle = "내 사진으로 지정"
    private let closeIdentifier = "photoTheme.close"

    func test_myPhotoOpensModalAndAutoPresentsPickerOnce() {
        let app = launchToSearchTheme()
        app.buttons[photoTitle].tap()

        // 모달 전환이 끝난 뒤 사진첩이 자동으로 떠야 한다
        dismissPicker(in: app)
        XCTAssertTrue(app.navigationBars[photoTitle].exists)
        XCTAssertTrue(app.staticTexts["배경으로 쓸 사진을 골라주세요"].exists)
        XCTAssertFalse(app.buttons["이미지 테마로 지정"].isEnabled)

        // 취소 후 다시 나타나도 자동으로 열지 않는다
        Thread.sleep(forTimeInterval: 2)
        XCTAssertFalse(pickerDismissButton(in: app).exists)
    }

    func test_closeReturnsToSearchTheme() {
        let app = launchToSearchTheme()
        app.buttons[photoTitle].tap()
        dismissPicker(in: app)

        app.buttons[closeIdentifier].tap()

        XCTAssertTrue(app.navigationBars[photoTitle].waitForDisappearance())
        XCTAssertTrue(app.buttons[photoTitle].isHittable)
    }

    func test_pickerButtonReopensPicker() {
        let app = launchToSearchTheme()
        app.buttons[photoTitle].tap()
        dismissPicker(in: app)

        app.buttons["사진첩에서 사진 고르기"].tap()

        dismissPicker(in: app)
        XCTAssertTrue(app.navigationBars[photoTitle].exists)
    }

    func test_pickingPhotoAndConfirmingSavesThemeAndContinues() {
        let app = launchToSearchTheme()
        app.buttons[photoTitle].tap()

        // 시뮬레이터 기본 사진 중 첫 장을 고른다 — 사진첩 격자 칸의 시스템 식별자
        // 사진첩은 별도 프로세스라 느린 CI 러너에서 10초를 넘기므로 30초까지 기다린다
        let photo = app.images.matching(identifier: "PXGGridLayout-Info").firstMatch
        XCTAssertTrue(photo.waitForExistence(timeout: 30), "사진첩에 사진이 없다")
        // 별도 프로세스 화면이라 isHittable이 늘 false다 — 좌표로 누른다
        photo.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()

        let confirm = app.buttons["이미지 테마로 지정"]
        XCTAssertTrue(confirm.waitForEnabled(true, timeout: 30), "사진을 고른 뒤 지정 버튼이 켜지지 않았다")
        confirm.tap()

        // 저장 후 모달이 닫히고 온보딩이 알 선택으로 이어진다
        XCTAssertTrue(app.staticTexts["함께할 알을 골라주세요"].waitForExistence(timeout: 30), "저장 후 알 선택 화면으로 넘어가지 않았다")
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

        let firstTopic = app.collectionViews.cells.firstMatch
        XCTAssertTrue(firstTopic.waitForExistence(timeout: 5))
        firstTopic.tap()
        app.buttons["다음"].tap()

        XCTAssertTrue(app.buttons[photoTitle].waitForExistence(timeout: 5))
        return app
    }

    /// iOS 버전에 따라 사진첩 버튼이 "취소"이거나 X("닫기")다 — 모달의 닫기 버튼은 제외
    private func pickerDismissButton(in app: XCUIApplication) -> XCUIElement {
        let predicate = NSPredicate(format: "label IN %@ AND identifier != %@",
                                    ["취소", "닫기", "Cancel", "Close"], closeIdentifier)
        return app.buttons.matching(predicate).firstMatch
    }

    private func dismissPicker(in app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        let button = pickerDismissButton(in: app)
        XCTAssertTrue(button.waitForExistence(timeout: 5), "사진첩이 열리지 않았다", file: file, line: line)
        button.tap()
        XCTAssertTrue(button.waitForDisappearance(), file: file, line: line)
    }
}
