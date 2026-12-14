import XCTest

/// 돌보기·레벨 조작·레벨업·부활이 수치·기분·버튼 상태에 반영되는 흐름. 날씨는 고정 날씨 시드로만 본다
@MainActor
final class PetUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func test_careRaisesStatChangesMoodAndDisablesFullStat() {
        let pet = openPet()
        XCTAssertEqual(pet.name.label, "테스트")
        XCTAssertEqual(pet.mood.label, "만족함")
        XCTAssertEqual(pet.experience.value as? String, "레벨 0, 0퍼센트")

        let satiety = pet.stat("satiety")
        XCTAssertEqual(satiety.value as? String, "70퍼센트")
        let feed = pet.careButton("satiety")
        XCTAssertTrue(feed.isEnabled)
        feed.tap()
        XCTAssertTrue(satiety.waitForValue("95퍼센트"))
        // 80 이상이면 더 돌볼 수 없다
        XCTAssertTrue(feed.waitForEnabled(false))

        for stat in ["hydration", "fun", "cleanliness"] {
            pet.careButton(stat).tap()
        }
        XCTAssertTrue(pet.mood.waitForLabel("행복함"))
        // 경험치 0이라 레벨업은 잠겨 있고, 살아 있어 부활 버튼은 숨어 있다
        XCTAssertFalse(pet.levelUp.isEnabled)
        XCTAssertFalse(pet.revive.exists)
    }

    func test_debugLevelButtonsMoveLevelAndCloseReturnsToExplore() {
        let pet = openPet()
        let experience = pet.experience
        let plus = pet.levelPlus
        pet.app.scroll(to: plus)
        plus.tap()
        XCTAssertTrue(experience.waitForValue("레벨 1, 0퍼센트"))
        pet.levelMinus.tap()
        XCTAssertTrue(experience.waitForValue("레벨 0, 0퍼센트"))

        pet.close.tap()
        XCTAssertTrue(ExploreVocabScreen(app: pet.app).library.waitForExistence(timeout: 5))
    }

    func test_levelUpButtonRaisesLevelWhenExperienceIsFull() {
        let pet = openPet("-uiTestingPetLevelUpReady")
        let experience = pet.experience
        XCTAssertEqual(experience.value as? String, "레벨 0, 100퍼센트")

        let levelUp = pet.levelUp
        pet.app.scroll(to: levelUp)
        XCTAssertTrue(levelUp.isEnabled)
        levelUp.tap()
        // 승급하면 경험치가 0부터 다시 쌓여 버튼이 잠긴다
        XCTAssertTrue(experience.waitForValue("레벨 1, 0퍼센트"))
        XCTAssertTrue(levelUp.waitForEnabled(false))
    }

    func test_deadPetShowsReviveAndReviveRestoresPet() {
        let pet = openPet("-uiTestingPetDead")
        let mood = pet.mood
        XCTAssertEqual(mood.label, "세상을 떠났어요")
        XCTAssertFalse(pet.careButton("satiety").isEnabled)

        let revive = pet.revive
        pet.app.scroll(to: revive)
        let alert = pet.reviveAlert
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
        XCTAssertTrue(pet.careButton("satiety").isEnabled)
    }

    func test_weatherBackgroundFollowsCurrentWeather() {
        let pet = openPet("-uiTestingWeather")
        XCTAssertTrue(pet.weather("rain").waitForExistence(timeout: 5))
    }

    private func openPet(_ seeds: String...) -> PetScreen {
        let app = XCUIApplication.launchMainFlow(seeds)
        ExploreVocabScreen(app: app).pet.tap()
        // 첫 진입에 위치 권한을 묻는다 — 거절해도 화면 흐름과 무관
        XCUIApplication.dismissSystemAlertIfNeeded()
        let pet = PetScreen(app: app)
        XCTAssertTrue(pet.name.waitForExistence(timeout: 5))
        return pet
    }
}
