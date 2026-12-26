@testable import Danogotchi
import Foundation
import Testing

@Suite(.tags(.integration))
@MainActor
final class DefaultInstallationIDRepositoryTests {
    private let suiteName = "InstallationIDTests.\(UUID().uuidString)"

    deinit {
        UserDefaults.standard.removePersistentDomain(forName: suiteName)
    }

    /// 실제 앱 설정을 건드리지 않도록 테스트 전용 suite를 쓴다
    private func makeDefaults() throws -> UserDefaults {
        try #require(UserDefaults(suiteName: suiteName))
    }

    @Test func idIsCreatedOnceAndStaysTheSameAcrossInstances() throws {
        let defaults = try makeDefaults()
        let first = DefaultInstallationIDRepository(defaults: defaults).installationID

        #expect(UUID(uuidString: first) != nil)
        #expect(DefaultInstallationIDRepository(defaults: defaults).installationID == first)
    }

    /// 재설치처럼 저장소가 비면 새 ID가 된다
    @Test func clearedStorageCreatesNewID() throws {
        let defaults = try makeDefaults()
        let before = DefaultInstallationIDRepository(defaults: defaults).installationID

        defaults.removePersistentDomain(forName: suiteName)

        #expect(DefaultInstallationIDRepository(defaults: defaults).installationID != before)
    }
}
