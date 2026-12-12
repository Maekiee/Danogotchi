@testable import Danogotchi
import Foundation
import Testing

@Suite(.tags(.integration))
final class DefaultUserSettingsRepositoryTests {
    private let suiteName = "UserSettingsTests.\(UUID().uuidString)"

    deinit {
        UserDefaults.standard.removePersistentDomain(forName: suiteName)
    }

    /// 실제 앱 설정을 건드리지 않도록 테스트 전용 suite를 쓴다
    private func makeDefaults() throws -> UserDefaults {
        try #require(UserDefaults(suiteName: suiteName))
    }

    @Test func firstLaunchDefaults() throws {
        let repository = try DefaultUserSettingsRepository(defaults: makeDefaults())

        #expect(repository.currentThemeUrl == nil)
        #expect(repository.currentThemeImageFileName == nil)
        #expect(!repository.hasSelectedTheme)
        #expect(repository.isStudyReminderEnabled, "키가 없는 첫 실행은 알림이 켜진 것으로 본다")
        #expect(repository.appearanceMode == .system, "키가 없는 첫 실행은 시스템 설정을 따른다")
    }

    @Test func valuesPersistAcrossInstancesUnderStableKeys() throws {
        let defaults = try makeDefaults()
        let writer = DefaultUserSettingsRepository(defaults: defaults)
        writer.currentThemeUrl = "https://images.example.test/a"
        writer.currentThemeImageFileName = "a.heic"
        writer.isStudyReminderEnabled = false
        writer.appearanceMode = .dark

        // 기존 사용자 데이터와 호환되려면 키 문자열이 바뀌면 안 된다
        #expect(defaults.string(forKey: "themeUrl") == "https://images.example.test/a")
        #expect(defaults.string(forKey: "themeImageFileName") == "a.heic")
        #expect(defaults.object(forKey: "studyReminderEnabled") as? Bool == false)
        #expect(defaults.integer(forKey: "appearanceMode") == AppearanceMode.dark.rawValue)

        let reader = DefaultUserSettingsRepository(defaults: defaults)
        #expect(reader.currentThemeUrl == "https://images.example.test/a")
        #expect(reader.currentThemeImageFileName == "a.heic")
        #expect(!reader.isStudyReminderEnabled)
        #expect(reader.appearanceMode == .dark)
        #expect(reader.hasSelectedTheme)
    }

    @Test func fileNameStreamStartsWithCurrentValueThenFollowsChanges() async throws {
        let repository = try DefaultUserSettingsRepository(defaults: makeDefaults())
        repository.currentThemeImageFileName = "first.heic"

        var iterator = repository.themeImageFileNameChanges.makeAsyncIterator()
        let initial = await iterator.next()
        #expect(initial == .some("first.heic"), "구독 즉시 저장된 값을 보낸다")

        repository.currentThemeImageFileName = "second.heic"
        let changed = await iterator.next()
        #expect(changed == .some("second.heic"))

        repository.currentThemeImageFileName = nil
        let cleared = await iterator.next()
        #expect(cleared == .some(nil), "파일이 사라진 상태도 그대로 흘린다")
    }

    @Test func themeUrlChangeDoesNotEmitOnFileNameStream() async throws {
        let repository = try DefaultUserSettingsRepository(defaults: makeDefaults())
        var iterator = repository.themeImageFileNameChanges.makeAsyncIterator()
        _ = await iterator.next()

        repository.currentThemeUrl = "https://images.example.test/b"
        repository.currentThemeImageFileName = "b.heic"

        // URL 변경은 스트림 대상이 아니므로 다음 값은 파일명이다
        let next = await iterator.next()
        #expect(next == .some("b.heic"))
    }
}
