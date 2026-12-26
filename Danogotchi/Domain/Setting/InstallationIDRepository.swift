import Foundation

/// 익명 설치 ID, 재설치 시 변경
@MainActor
public protocol InstallationIDRepository: Sendable {
    var installationID: String { get }
}
