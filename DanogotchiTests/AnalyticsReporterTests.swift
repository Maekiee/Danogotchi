@testable import Danogotchi
import Foundation
import Testing

@MainActor
final class AnalyticsReporterTests {
    @Test func isTestRunWhenUnitTestHostEnvironmentExists() {
        #expect(AnalyticsReporter.isTestRun(
            environment: ["XCTestConfigurationFilePath": "/tmp/a.xctestconfiguration"],
            arguments: []
        ))
    }

    @Test func isTestRunWhenUITestArgumentExists() {
        #expect(AnalyticsReporter.isTestRun(environment: [:], arguments: ["Danogotchi", "-uiTestingReset"]))
    }

    @Test func isTestRunWhenScenarioUITestEnvironmentExists() {
        #expect(AnalyticsReporter.isTestRun(environment: ["STUDY_STATS_UI_TEST": "empty"], arguments: ["Danogotchi"]))
        #expect(AnalyticsReporter.isTestRun(environment: ["CALENDAR_UI_TEST": "empty"], arguments: ["Danogotchi"]))
    }

    @Test func isNotTestRunForNormalLaunch() {
        #expect(!AnalyticsReporter.isTestRun(environment: [:], arguments: ["Danogotchi"]))
    }

    @Test func emptyAPIKeyLeavesReporterUnconfigured() {
        AnalyticsReporter.configure(apiKey: "", userID: "installation-id")

        #expect(!AnalyticsReporter.isConfigured)
        // 설정 전 호출은 아무것도 하지 않아야 한다
        AnalyticsReporter.track(name: "quiz_completed", properties: [:])
        AnalyticsReporter.screenViewed("QuizViewController")
    }
}
