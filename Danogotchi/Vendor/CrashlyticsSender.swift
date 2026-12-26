import FirebaseCrashlytics
import Foundation
import Util

/// Crashlytics로 오류 기록 전송, FirebaseApp.configure() 뒤에 사용
struct CrashlyticsSender: CrashReportSending {
    func setUserID(_ id: String) {
        Crashlytics.crashlytics().setUserID(id)
    }

    func setValue(_ value: Any, forKey key: String) {
        Crashlytics.crashlytics().setCustomValue(value, forKey: key)
    }

    func record(_ error: NSError) {
        Crashlytics.crashlytics().record(error: error)
    }

    func log(_ message: String) {
        Crashlytics.crashlytics().log(message)
    }
}
