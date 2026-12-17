import Foundation
import MetricKit

/// MetricKit hang 진단을 Crashlytics non-fatal로 전송
final class HangDiagnosticsReporter: NSObject, MXMetricManagerSubscriber, Sendable {
    static let shared = HangDiagnosticsReporter()

    override private init() {
        super.init()
    }

    /// 진단 구독 시작, 앱 시작 시 한 번만 호출
    func start() {
        MXMetricManager.shared.add(self)
    }

    func didReceive(_ payloads: [MXDiagnosticPayload]) {
        for hang in payloads.flatMap({ $0.hangDiagnostics ?? [] }) {
            CrashReporter.record(Self.error(hangDuration: hang.hangDuration, buildVersion: hang.metaData.applicationBuildVersion))
        }
    }

    /// 모든 hang을 한 이슈로 묶는 에러 생성
    static func error(hangDuration: Measurement<UnitDuration>, buildVersion: String) -> NSError {
        NSError(domain: "danogotchi.metrickit.hang", code: 0, userInfo: [
            CrashReporter.InfoKey.hangDurationMs: Int(hangDuration.converted(to: .milliseconds).value.rounded()),
            CrashReporter.InfoKey.appBuildVersion: buildVersion
        ])
    }
}
