import AmplitudeSwift
import Foundation

/// Amplitude 전송 진입점, 설정 전 호출은 무시
@MainActor
enum AnalyticsReporter {
    private static var amplitude: Amplitude?

    static var isConfigured: Bool {
        amplitude != nil
    }

    /// 빈 키(Release 키 미설정·APP_SECRETS 누락)면 시작하지 않음
    static func configure(apiKey: String, userID: String) {
        guard !apiKey.isEmpty else {
            AppLogger.lifecycle.warning("Amplitude API 키가 비어 있어 이벤트를 보내지 않음")
            return
        }
        #if DEBUG
            let logLevel = LogLevelEnum.debug
        #else
            let logLevel = LogLevelEnum.warn
        #endif
        amplitude = Amplitude(configuration: Configuration(
            apiKey: apiKey,
            logLevel: logLevel,
            serverZone: .US,
            trackingOptions: TrackingOptions().disableTrackIDFV(),
            autocapture: [.sessions, .appLifecycles],
            // 웹 설정으로 자동 수집이 켜지지 않게 막음
            enableAutoCaptureRemoteConfig: false,
            // SDK 진단의 크래시 시그널 핸들러가 Crashlytics와 충돌함
            enableDiagnostics: false,
            userId: userID
        ))
    }

    static func track(name: String, properties: [String: Any]) {
        amplitude?.track(eventType: name, eventProperties: properties)
    }

    static func screenViewed(_ name: String) {
        amplitude?.track(event: ScreenViewedEvent(screenName: name))
    }

    /// 단위 테스트 호스트·UI 테스트 실행이면 전송하지 않음
    /// UI 테스트는 `-uiTesting*` 인자나 `*_UI_TEST` 환경 변수(StudyStats·Calendar)로 앱을 띄움
    nonisolated static func isTestRun(environment: [String: String], arguments: [String]) -> Bool {
        environment["XCTestConfigurationFilePath"] != nil
            || arguments.contains { $0.hasPrefix("-uiTesting") }
            || environment.keys.contains { $0.hasSuffix("_UI_TEST") }
    }
}
