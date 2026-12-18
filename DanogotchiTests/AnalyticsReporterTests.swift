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
        AnalyticsReporter.track(name: "quiz_completed", properties: [:])
        AnalyticsReporter.screenViewed("QuizViewController")
    }
}
