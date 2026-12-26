import Domain
import Foundation
import Util

public final class DefaultUserSettingsRepository: UserSettingsRepository {
    private enum Keys {
        static let themeUrl = "themeUrl"
        static let themeImageFileName = "themeImageFileName"
        static let studyReminder = "studyReminderEnabled"
        static let appearanceMode = "appearanceMode"
    }

    // swiftlint:disable:next concurrency_escape_hatch - UserDefaults는 스레드 안전하지만 SDK에 Sendable 표시가 없음
    private nonisolated(unsafe) let defaults: UserDefaults
    private let themeImageFileNameBroadcaster = AsyncBroadcaster<String?>()

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public var themeImageFileNameChanges: AsyncStream<String?> {
        themeImageFileNameBroadcaster.stream(current: { self.currentThemeImageFileName })
    }

    public var currentThemeUrl: String? {
        get { defaults.string(forKey: Keys.themeUrl) }
        set { defaults.set(newValue, forKey: Keys.themeUrl) }
    }

    public var currentThemeImageFileName: String? {
        get { defaults.string(forKey: Keys.themeImageFileName) }
        set {
            defaults.set(newValue, forKey: Keys.themeImageFileName)
            themeImageFileNameBroadcaster.send(newValue)
        }
    }

    public var isStudyReminderEnabled: Bool {
        get { defaults.object(forKey: Keys.studyReminder) as? Bool ?? true }
        set { defaults.set(newValue, forKey: Keys.studyReminder) }
    }

    public var appearanceMode: AppearanceMode {
        get { AppearanceMode(rawValue: defaults.integer(forKey: Keys.appearanceMode)) ?? .system }
        set { defaults.set(newValue.rawValue, forKey: Keys.appearanceMode) }
    }
}
