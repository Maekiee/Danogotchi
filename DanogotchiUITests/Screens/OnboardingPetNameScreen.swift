import XCTest

/// 온보딩 펫 이름 입력 화면
@MainActor
struct OnboardingPetNameScreen {
    let app: XCUIApplication

    var title: XCUIElement { app.staticTexts["이름을 지어주세요"] }
    var field: XCUIElement { app.textFields["petName.field"] }
    var done: XCUIElement { app.buttons["petName.done"] }
    var error: XCUIElement { app.staticTexts["petName.error"] }
}
