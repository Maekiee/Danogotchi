import Foundation

/// 오류 기록을 보내는 외부 SDK, 민감 정보를 지운 값만 받음
public protocol CrashReportSending: Sendable {
    func setUserID(_ id: String)
    func setValue(_ value: Any, forKey key: String)
    func record(_ error: NSError)
    func log(_ message: String)
}
