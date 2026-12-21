import XCTest

/// UI 테스트들이 공유하는 실행·조회 도우미
extension XCUIApplication {
    /// 첫 설치 상태로 실행한다. 시스템 버튼 문구(취소·닫기)를 한국어로 고정
    static func launchFresh(seed: String..., environment: [String: String] = [:]) -> XCUIApplication {
        launch(seeds: seed, environment: environment)
    }

    /// 온보딩을 건너뛰고 여행 단어장을 학습 중인 탐색 화면으로 실행한다. 펫 상태 등 시드를 덧붙일 수 있다
    static func launchMainFlow(_ seeds: [String] = []) -> XCUIApplication {
        let app = launch(seeds: ["-uiTestingMainFlow"] + seeds, environment: [:])
        XCTAssertTrue(ExploreVocabScreen(app: app).library.waitForExistence(timeout: 10))
        return app
    }

    private static func launch(seeds: [String], environment: [String: String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestingReset"] + seeds + ["-AppleLanguages", "(ko)", "-AppleLocale", "ko_KR"]
        app.launchEnvironment = environment
        app.launch()
        dismissSystemAlertIfNeeded()
        return app
    }

    /// 셀·커스텀 뷰처럼 요소 타입을 못 박기 어려운 식별자를 찾는다
    func element(_ identifier: String) -> XCUIElement {
        descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    /// 알림·위치 권한 알럿은 시뮬레이터에 한 번 결정되면 다시 묻지 않는다 — 있으면 거절한다
    static func dismissSystemAlertIfNeeded(timeout: TimeInterval = 3) {
        let alert = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.firstMatch
        guard alert.waitForExistence(timeout: timeout) else { return }
        let deny = alert.buttons.matching(
            NSPredicate(format: "label IN %@", ["허용 안 함", "Don't Allow", "Don’t Allow"])
        ).firstMatch
        if deny.exists {
            deny.tap()
        } else {
            // 첫 버튼이 "허용 안 함"인 알림 권한 알럿
            alert.buttons.element(boundBy: 0).tap()
        }
    }

    func scroll(to element: XCUIElement, maxSwipes: Int = 10) {
        for _ in 0..<maxSwipes where !element.isHittable {
            swipeUp()
        }
        XCTAssertTrue(element.isHittable, "스크롤로 도달하지 못함: \(element)")
    }
}

extension XCUIElement {
    func waitForDisappearance(timeout: TimeInterval = 5) -> Bool {
        wait(NSPredicate(format: "exists == false"), timeout: timeout)
    }

    func waitForValue(_ value: String, timeout: TimeInterval = 5) -> Bool {
        wait(NSPredicate(format: "value == %@", value), timeout: timeout)
    }

    func waitForLabel(_ label: String, timeout: TimeInterval = 5) -> Bool {
        wait(NSPredicate(format: "label == %@", label), timeout: timeout)
    }

    func waitForLabel(containing text: String, timeout: TimeInterval = 5) -> Bool {
        wait(NSPredicate(format: "label CONTAINS %@", text), timeout: timeout)
    }

    func waitForEnabled(_ enabled: Bool, timeout: TimeInterval = 5) -> Bool {
        wait(NSPredicate(format: "isEnabled == %@", NSNumber(value: enabled)), timeout: timeout)
    }

    func waitForHittable(timeout: TimeInterval = 5) -> Bool {
        wait(NSPredicate(format: "isHittable == true"), timeout: timeout)
    }

    private func wait(_ predicate: NSPredicate, timeout: TimeInterval) -> Bool {
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: self)
        return XCTWaiter().wait(for: [expectation], timeout: timeout) == .completed
    }
}

@MainActor
extension XCTestCase {
    /// 결과 번들에 남겨 화면을 눈으로 확인한다
    func attachScreen(_ app: XCUIApplication, name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
