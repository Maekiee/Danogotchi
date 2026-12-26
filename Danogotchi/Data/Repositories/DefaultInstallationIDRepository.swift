import Domain
import Foundation

/// 익명 설치 ID 생성·조회
public final class DefaultInstallationIDRepository: InstallationIDRepository {
    private static let key = "installationID"

    private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public var installationID: String {
        if let saved = defaults.string(forKey: Self.key) { return saved }
        let created = UUID().uuidString
        defaults.set(created, forKey: Self.key)
        return created
    }
}
