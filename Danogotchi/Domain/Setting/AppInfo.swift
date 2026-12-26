import Foundation

/// 앱 버전과 기기 정보, 버전을 읽을 수 없으면 appVersion은 nil
public struct AppInfo: Equatable, Sendable {
    public let appVersion: String?
    public let deviceModel: String
    public let systemVersion: String
    public let installationID: String

    public init(appVersion: String?, deviceModel: String, systemVersion: String, installationID: String) {
        self.appVersion = appVersion
        self.deviceModel = deviceModel
        self.systemVersion = systemVersion
        self.installationID = installationID
    }
}
