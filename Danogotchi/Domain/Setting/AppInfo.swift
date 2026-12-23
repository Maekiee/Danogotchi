import Foundation

/// 앱 버전과 기기 정보, 버전을 읽을 수 없으면 appVersion은 nil
struct AppInfo: Equatable, Sendable {
    let appVersion: String?
    let deviceModel: String
    let systemVersion: String
    let installationID: String
}
