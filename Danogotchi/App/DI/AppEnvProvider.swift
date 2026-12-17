import Foundation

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

    init(installationID: String) {
        let rawVersion = (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "N/A"
        appVersion = rawVersion
        appVersionDisplay = rawVersion == "N/A" ? "N/A" : "v \(rawVersion)"
        deviceModel = Self.machineIdentifier
        systemVersion = Self.versionText(ProcessInfo.processInfo.operatingSystemVersion)
        self.installationID = installationID
    }

    /// UIDevice.systemVersion과 같은 모양, 패치가 0이면 생략
    static func versionText(_ version: OperatingSystemVersion) -> String {
        let text = "\(version.majorVersion).\(version.minorVersion)"
        return version.patchVersion == 0 ? text : "\(text).\(version.patchVersion)"
    }

    /// "iPhone18,3" 같은 기기 식별자
    private static var machineIdentifier: String {
        #if targetEnvironment(simulator)
            // 시뮬레이터의 uname은 Mac의 arm64를 줌
            return ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"] ?? "Simulator"
        #else
            var info = utsname()
            uname(&info)
            return withUnsafeBytes(of: info.machine) { String(bytes: $0.prefix { $0 != 0 }, encoding: .utf8) } ?? "Unknown"
        #endif
    }
}
