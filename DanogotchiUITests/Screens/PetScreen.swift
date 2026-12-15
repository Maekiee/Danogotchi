import XCTest

/// 펫 화면
@MainActor
struct PetScreen {
    let app: XCUIApplication

    var name: XCUIElement { app.staticTexts["pet.name"] }
    var mood: XCUIElement { app.staticTexts["pet.mood"] }
    var experience: XCUIElement { app.element("pet.experience") }
    var levelUp: XCUIElement { app.buttons["pet.levelUp"] }
    var revive: XCUIElement { app.buttons["pet.revive"] }
    var levelPlus: XCUIElement { app.buttons["pet.levelPlus"] }
    var levelMinus: XCUIElement { app.buttons["pet.levelMinus"] }
    var close: XCUIElement { app.buttons["pet.close"] }
    var reviveAlert: XCUIElement { app.alerts["부활"] }

    func stat(_ name: String) -> XCUIElement {
        app.element("pet.stat.\(name)")
    }

    func careButton(_ name: String) -> XCUIElement {
        app.buttons["pet.care.\(name)"]
    }

    func weather(_ type: String) -> XCUIElement {
        app.element("pet.weather.\(type)")
    }
}
