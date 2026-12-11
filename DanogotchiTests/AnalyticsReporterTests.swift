@testable import Danogotchi
import XCTest

final class AnalyticsReporterTests: XCTestCase {
    func test_isTestRunWhenUnitTestHostEnvironmentExists() {
        XCTAssertTrue(AnalyticsReporter.isTestRun(
            environment: ["XCTestConfigurationFilePath": "/tmp/a.xctestconfiguration"],
            arguments: []
        ))
    }

    func test_isTestRunWhenUITestArgumentExists() {
        XCTAssertTrue(AnalyticsReporter.isTestRun(environment: [:], arguments: ["Danogotchi", "-uiTestingReset"]))
    }

    func test_isTestRunWhenScenarioUITestEnvironmentExists() {
        XCTAssertTrue(AnalyticsReporter.isTestRun(environment: ["STUDY_STATS_UI_TEST": "empty"], arguments: ["Danogotchi"]))
        XCTAssertTrue(AnalyticsReporter.isTestRun(environment: ["CALENDAR_UI_TEST": "empty"], arguments: ["Danogotchi"]))
    }

    func test_isNotTestRunForNormalLaunch() {
        XCTAssertFalse(AnalyticsReporter.isTestRun(environment: [:], arguments: ["Danogotchi"]))
    }

    func test_emptyAPIKeyLeavesReporterUnconfigured() {
        AnalyticsReporter.configure(apiKey: "", userID: "installation-id")

        XCTAssertFalse(AnalyticsReporter.isConfigured)
        // 설정 전 호출은 아무것도 하지 않아야 한다
        AnalyticsReporter.track(name: "quiz_completed", properties: [:])
        AnalyticsReporter.screenViewed("QuizViewController")
    }
}
