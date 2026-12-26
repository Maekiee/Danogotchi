import Foundation

public protocol AppEnvProvider: Sendable {
    var appInfo: AppInfo { get }
}
