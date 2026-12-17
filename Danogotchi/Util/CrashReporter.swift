import CoreData
import FirebaseCrashlytics
import Foundation
import OSLog

enum CrashReporter {
    /// Crashlytics 전송을 허용하는 userInfo 키
    enum InfoKey {
        static let httpStatus = "http_status"
        static let urlErrorCode = "url_error_code"
        static let decodingKind = "decoding_kind"
        static let codingPath = "coding_path"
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
    enum CustomKey: String {
        case currentScreen = "current_screen"
        case networkType = "network_type"
        case lowPowerMode = "low_power_mode"
        case appLanguage = "app_language"
        case vocabCountBucket = "vocab_count_bucket"
        case petStage = "pet_stage"
    }

    private static let recordRule = OSAllocatedUnfairLock<@Sendable (Error) -> Bool>(initialState: { _ in true })

    /// 어느 스레드에서든 읽으므로 잠금으로 보호
    static var shouldRecord: @Sendable (Error) -> Bool {
        get { recordRule.withLock { $0 } }
        set { recordRule.withLock { $0 = newValue } }
    }

    /// 익명 설치 ID 설정, 기기 식별자·개인정보 사용 금지
    static func setUserID(_ id: String) {
        Crashlytics.crashlytics().setUserID(id)
    }

    static func setValue(_ value: Any, for key: CustomKey) {
        Crashlytics.crashlytics().setCustomValue(value, forKey: key.rawValue)
    }

    /// 화면 breadcrumb와 current_screen 갱신, Amplitude 화면 조회 전송
    @MainActor static func screenDidAppear(_ name: String) {
        log("screen: \(name)")
        #if DEBUG
            // SwiftUI 전환 전후 화면 진입 순서 비교용
            AppLogger.ui.debug("screen: \(name, privacy: .public)")
        #endif
        setValue(name, for: .currentScreen)
        AnalyticsReporter.screenViewed(name)
    }

    /// non-fatal 에러 기록
    static func record(_ error: Error) {
        guard shouldRecord(error) else { return }
        Crashlytics.crashlytics().record(error: sanitized(error))
    }

    /// breadcrumb용 맥락 로그, 단독 전송 없음
    static func log(_ message: String) {
        Crashlytics.crashlytics().log(message)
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
