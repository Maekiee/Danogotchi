import Domain
import Foundation

struct DefaultAppEnvProvider: AppEnvProvider {
    let appInfo: AppInfo

    init(installationID: String) {
        appInfo = AppInfo(
            appVersion: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String,
            deviceModel: Self.machineIdentifier,
            systemVersion: Self.versionText(ProcessInfo.processInfo.operatingSystemVersion),
            installationID: installationID
        )
    }

    /// UIDevice.systemVersion과 같은 모양, 패치가 0이면 생략
    static func versionText(_ version: OperatingSystemVersion) -> String {
        let text = "\(version.majorVersion).\(version.minorVersion)"
        return version.patchVersion == 0 ? text : "\(text).\(version.patchVersion)"
    }

    private static var machineIdentifier: String {
        #if targetEnvironment(simulator)
            return ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"] ?? "Simulator"
        #else
            var info = utsname()
            uname(&info)
            return withUnsafeBytes(of: info.machine) { String(bytes: $0.prefix { $0 != 0 }, encoding: .utf8) } ?? "Unknown"
        #endif
    }
}
