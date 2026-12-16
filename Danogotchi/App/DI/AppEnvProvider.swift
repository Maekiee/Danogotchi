import UIKit

protocol AppEnvProvider: Sendable {
    var appVersion: String { get }
    var appVersionDisplay: String { get }
    var deviceModel: String { get }
    var systemVersion: String { get }
    var installationID: String { get }
}

struct DefaultAppEnvProvider: AppEnvProvider {
    let appVersion: String
    let appVersionDisplay: String
    let deviceModel: String
    let systemVersion: String
    let installationID: String

    @MainActor init(installationID: String) {
        let rawVersion = (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "N/A"
        appVersion = rawVersion
        appVersionDisplay = rawVersion == "N/A" ? "N/A" : "v \(rawVersion)"
        deviceModel = UIDevice.current.model
        systemVersion = UIDevice.current.systemVersion
        self.installationID = installationID
    }
}
