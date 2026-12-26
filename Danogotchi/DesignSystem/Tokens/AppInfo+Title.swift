import Domain
import Foundation

extension AppInfo {
    public var versionTitle: String { appVersion.map { "v \($0)" } ?? "N/A" }
}
