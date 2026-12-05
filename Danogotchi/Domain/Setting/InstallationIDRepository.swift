import Foundation

/// 익명 설치 ID, 재설치 시 변경
protocol InstallationIDRepository {
    var installationID: String { get }
}
