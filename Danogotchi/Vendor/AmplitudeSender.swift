import AmplitudeSwift
import Foundation
import Util

/// Amplitude로 사용 기록 전송
public struct AmplitudeSender: AnalyticsSending {
    private let amplitude: Amplitude

    /// 빈 키(Release 키 미설정·APP_SECRETS 누락)면 만들지 않음
    public init?(apiKey: String, userID: String) {
        guard !apiKey.isEmpty else {
            AppLogger.lifecycle.warning("Amplitude API 키가 비어 있어 이벤트를 보내지 않음")
            return nil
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
            enableAutoCaptureRemoteConfig: false,
            enableDiagnostics: false,
            userId: userID
        ))
    }

    public func track(name: String, properties: [String: Any]) {
        amplitude.track(eventType: name, eventProperties: properties)
    }

    public func screenViewed(_ name: String) {
        amplitude.track(event: ScreenViewedEvent(screenName: name))
    }
}
