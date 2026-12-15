import XCTest

/// 온보딩 관심 주제 선택 화면
@MainActor
struct OnboardingInterestScreen {
    let app: XCUIApplication

    var title: XCUIElement { app.staticTexts["관심 있는 주제를 골라주세요"] }
    var next: XCUIElement { app.buttons["interest.next"] }
    /// 라벨로 찾는 다음 버튼
    var nextByLabel: XCUIElement { app.buttons["다음"] }
    var firstTopic: XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH %@", "interest.cell.")).firstMatch
    }

    func cell(_ topic: String) -> XCUIElement {
        app.element("interest.cell.\(topic)")
    }
}
