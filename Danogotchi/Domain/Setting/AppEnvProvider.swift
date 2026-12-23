import Foundation

protocol AppEnvProvider: Sendable {
    var appInfo: AppInfo { get }
}
