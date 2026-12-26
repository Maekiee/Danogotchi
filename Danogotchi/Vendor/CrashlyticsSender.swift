import FirebaseCrashlytics
import Foundation
import Util

/// Crashlytics로 오류 기록 전송, FirebaseApp.configure() 뒤에 사용
public struct CrashlyticsSender: CrashReportSending {
    public init() {}

    public func setUserID(_ id: String) {
        Crashlytics.crashlytics().setUserID(id)
    }

    public func setValue(_ value: Any, forKey key: String) {
        Crashlytics.crashlytics().setCustomValue(value, forKey: key)
    }

    public func record(_ error: NSError) {
        Crashlytics.crashlytics().record(error: error)
    }

    public func log(_ message: String) {
        Crashlytics.crashlytics().log(message)
    }
}
