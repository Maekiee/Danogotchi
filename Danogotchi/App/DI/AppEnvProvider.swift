import UIKit

protocol AppEnvProvider {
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

    init(installationID: String) {
        let rawVersion = (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "N/A"
        self.appVersion = rawVersion
        self.appVersionDisplay = rawVersion == "N/A" ? "N/A" : "v \(rawVersion)"
        self.deviceModel = UIDevice.current.model
        self.systemVersion = UIDevice.current.systemVersion
        self.installationID = installationID
    }
}
