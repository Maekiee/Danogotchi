import XCTest

/// 돌보기·레벨 조작·레벨업·부활이 수치·기분·버튼 상태에 반영되는 흐름. 날씨는 고정 날씨 시드로만 본다
@MainActor
final class PetUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func test_careRaisesStatChangesMoodAndDisablesFullStat() {
        let app = openPet()
        XCTAssertEqual(app.staticTexts["pet.name"].label, "테스트")
        XCTAssertEqual(app.staticTexts["pet.mood"].label, "만족함")
        XCTAssertEqual(app.element("pet.experience").value as? String, "레벨 0, 0퍼센트")

        let satiety = app.element("pet.stat.satiety")
        XCTAssertEqual(satiety.value as? String, "70퍼센트")
        let feed = app.buttons["pet.care.satiety"]
        XCTAssertTrue(feed.isEnabled)
        feed.tap()
        XCTAssertTrue(satiety.waitForValue("95퍼센트"))
        // 80 이상이면 더 돌볼 수 없다
        XCTAssertTrue(feed.waitForEnabled(false))

        for stat in ["hydration", "fun", "cleanliness"] {
            app.buttons["pet.care.\(stat)"].tap()
        }
        XCTAssertTrue(app.staticTexts["pet.mood"].waitForLabel("행복함"))
        // 경험치 0이라 레벨업은 잠겨 있고, 살아 있어 부활 버튼은 숨어 있다
        XCTAssertFalse(app.buttons["pet.levelUp"].isEnabled)
        XCTAssertFalse(app.buttons["pet.revive"].exists)
    }

    func test_debugLevelButtonsMoveLevelAndCloseReturnsToExplore() {
        let app = openPet()
        let experience = app.element("pet.experience")
        let plus = app.buttons["pet.levelPlus"]
        app.scroll(to: plus)
        plus.tap()
        XCTAssertTrue(experience.waitForValue("레벨 1, 0퍼센트"))
        app.buttons["pet.levelMinus"].tap()
        XCTAssertTrue(experience.waitForValue("레벨 0, 0퍼센트"))

        app.buttons["pet.close"].tap()
        XCTAssertTrue(app.buttons["explore.library"].waitForExistence(timeout: 5))
    }

    func test_levelUpButtonRaisesLevelWhenExperienceIsFull() {
        let app = openPet("-uiTestingPetLevelUpReady")
        let experience = app.element("pet.experience")
        XCTAssertEqual(experience.value as? String, "레벨 0, 100퍼센트")

        let levelUp = app.buttons["pet.levelUp"]
        app.scroll(to: levelUp)
        XCTAssertTrue(levelUp.isEnabled)
        levelUp.tap()
        // 승급하면 경험치가 0부터 다시 쌓여 버튼이 잠긴다
        XCTAssertTrue(experience.waitForValue("레벨 1, 0퍼센트"))
        XCTAssertTrue(levelUp.waitForEnabled(false))
    }

    func test_deadPetShowsReviveAndReviveRestoresPet() {
        let app = openPet("-uiTestingPetDead")
        let mood = app.staticTexts["pet.mood"]
        XCTAssertEqual(mood.label, "세상을 떠났어요")
        XCTAssertFalse(app.buttons["pet.care.satiety"].isEnabled)

        let revive = app.buttons["pet.revive"]
        app.scroll(to: revive)
        let alert = app.alerts["부활"]
        // 경험치 차감 확인을 취소하면 그대로 사망 상태다
        revive.tap()
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        alert.buttons["취소"].tap()
        XCTAssertTrue(alert.waitForDisappearance())
        XCTAssertEqual(mood.label, "세상을 떠났어요")

        revive.tap()
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        alert.buttons["확인"].tap()
        XCTAssertTrue(revive.waitForDisappearance())
        XCTAssertNotEqual(mood.label, "세상을 떠났어요")
        XCTAssertTrue(app.buttons["pet.care.satiety"].isEnabled)
    }

    func test_weatherBackgroundFollowsCurrentWeather() {
        let app = openPet("-uiTestingWeather")
        XCTAssertTrue(app.element("pet.weather.rain").waitForExistence(timeout: 5))
    }

    private func openPet(_ seeds: String...) -> XCUIApplication {
        let app = XCUIApplication.launchMainFlow(seeds)
        app.buttons["explore.pet"].tap()
        // 첫 진입에 위치 권한을 묻는다 — 거절해도 화면 흐름과 무관
        XCUIApplication.dismissSystemAlertIfNeeded()
        XCTAssertTrue(app.staticTexts["pet.name"].waitForExistence(timeout: 5))
        return app
    }
}
