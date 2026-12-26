import Domain
import Foundation

extension AppInfo {
    var versionTitle: String { appVersion.map { "v \($0)" } ?? "N/A" }
}
