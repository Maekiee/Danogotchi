import CoreData
import Foundation
import OSLog

public enum CrashReporter {
    /// Crashlytics 전송을 허용하는 userInfo 키
    public enum InfoKey {
        public static let httpStatus = "http_status"
        public static let urlErrorCode = "url_error_code"
        public static let decodingKind = "decoding_kind"
        public static let codingPath = "coding_path"
        static let underlyingDomain = "underlying_domain"
        static let underlyingCode = "underlying_code"
        static let hangDurationMs = "hang_duration_ms"
        static let appBuildVersion = "app_build_version"

        fileprivate static let allowed: Set<String> = [
            httpStatus, urlErrorCode, decodingKind, codingPath, hangDurationMs, appBuildVersion,
            NSSQLiteErrorDomain, NSValidationKeyErrorKey
        ]
    }

    /// Crashlytics custom key 이름
    public enum CustomKey: String, Sendable {
        case currentScreen = "current_screen"
        case networkType = "network_type"
        case lowPowerMode = "low_power_mode"
        case appLanguage = "app_language"
        case vocabCountBucket = "vocab_count_bucket"
        case petStage = "pet_stage"
    }

    private static let recordRule = OSAllocatedUnfairLock<@Sendable (Error) -> Bool>(initialState: { _ in true })

    public static var shouldRecord: @Sendable (Error) -> Bool {
        get { recordRule.withLock { $0 } }
        set { recordRule.withLock { $0 = newValue } }
    }

    private static let connectedSender = OSAllocatedUnfairLock<CrashReportSending?>(initialState: nil)

    static var sender: CrashReportSending? { connectedSender.withLock { $0 } }

    /// 기록을 보낼 SDK 연결, 연결 전 호출은 무시
    public static func connect(_ sender: CrashReportSending) {
        connectedSender.withLock { $0 = sender }
    }

    /// 익명 설치 ID 설정, 기기 식별자·개인정보 사용 금지
    public static func setUserID(_ id: String) {
        sender?.setUserID(id)
    }

    public static func setValue(_ value: Any, for key: CustomKey) {
        sender?.setValue(value, forKey: key.rawValue)
    }

    /// 화면 breadcrumb와 current_screen 갱신, Amplitude 화면 조회 전송
    @MainActor public static func screenDidAppear(_ name: String) {
        log("screen: \(name)")
        #if DEBUG
            AppLogger.ui.debug("screen: \(name, privacy: .public)")
        #endif
        setValue(name, for: .currentScreen)
        AnalyticsReporter.screenViewed(name)
    }

    /// non-fatal 에러 기록
    public static func record(_ error: Error) {
        guard shouldRecord(error) else { return }
        sender?.record(sanitized(error))
    }

    /// breadcrumb용 맥락 로그, 단독 전송 없음
    public static func log(_ message: String) {
        sender?.log(message)
    }

    /// 민감 정보 제거를 위해 허용된 userInfo 키만 유지
    static func sanitized(_ error: Error) -> NSError {
        let nsError = error as NSError
        var userInfo = nsError.userInfo.filter { InfoKey.allowed.contains($0.key) }
        if let underlying = nsError.userInfo[NSUnderlyingErrorKey] as? NSError {
            userInfo[NSUnderlyingErrorKey] = sanitized(underlying)
            userInfo[InfoKey.underlyingDomain] = underlying.domain
            userInfo[InfoKey.underlyingCode] = underlying.code
        }
        return NSError(domain: nsError.domain, code: nsError.code, userInfo: userInfo)
    }
}
