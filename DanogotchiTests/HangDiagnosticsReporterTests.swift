@testable import Danogotchi
import Foundation
import Testing

final class HangDiagnosticsReporterTests {
    @Test func hangBecomesFixedDomainWithDurationAndBuildInUserInfo() {
        let error = HangDiagnosticsReporter.error(
            hangDuration: Measurement(value: 2.5, unit: .seconds), buildVersion: "42"
        )

        #expect(error.domain == "danogotchi.metrickit.hang")
        #expect(error.code == 0, "시간·빌드가 달라도 같은 이슈로 묶인다")
        #expect(error.userInfo[CrashReporter.InfoKey.hangDurationMs] as? Int == 2500)
        #expect(error.userInfo[CrashReporter.InfoKey.appBuildVersion] as? String == "42")
    }

    @Test func fractionalMillisecondsAreRounded() {
        let error = HangDiagnosticsReporter.error(
            hangDuration: Measurement(value: 1234.6, unit: .milliseconds), buildVersion: "1"
        )

        #expect(error.userInfo[CrashReporter.InfoKey.hangDurationMs] as? Int == 1235)
    }

    /// 정화 단계가 허용 키만 남기므로 hang 키가 허용 목록에 있어야 전송된다
    @Test func sanitizedKeepsHangKeys() {
        let error = HangDiagnosticsReporter.error(hangDuration: Measurement(value: 3, unit: .seconds), buildVersion: "7")

        let sanitized = CrashReporter.sanitized(error)

        #expect(sanitized.userInfo[CrashReporter.InfoKey.hangDurationMs] as? Int == 3000)
        #expect(sanitized.userInfo[CrashReporter.InfoKey.appBuildVersion] as? String == "7")
    }
}
