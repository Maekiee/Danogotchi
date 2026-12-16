import Foundation

final class DefaultUserSettingsRepository: UserSettingsRepository {
    private enum Keys {
        static let themeUrl = "themeUrl"
        static let themeImageFileName = "themeImageFileName"
        static let studyReminder = "studyReminderEnabled"
        static let appearanceMode = "appearanceMode"
    }

    private nonisolated(unsafe) let defaults: UserDefaults
    private let themeImageFileNameBroadcaster = AsyncBroadcaster<String?>()

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var themeImageFileNameChanges: AsyncStream<String?> {
        themeImageFileNameBroadcaster.stream(current: { self.currentThemeImageFileName })
    }

    var currentThemeUrl: String? {
        get { defaults.string(forKey: Keys.themeUrl) }
        set { defaults.set(newValue, forKey: Keys.themeUrl) }
    }

    var currentThemeImageFileName: String? {
        get { defaults.string(forKey: Keys.themeImageFileName) }
        set {
            defaults.set(newValue, forKey: Keys.themeImageFileName)
            themeImageFileNameBroadcaster.send(newValue)
        }
    }

    var isStudyReminderEnabled: Bool {
        get { defaults.object(forKey: Keys.studyReminder) as? Bool ?? true }
        set { defaults.set(newValue, forKey: Keys.studyReminder) }
    }

    var appearanceMode: AppearanceMode {
        get { AppearanceMode(rawValue: defaults.integer(forKey: Keys.appearanceMode)) ?? .system }
        set { defaults.set(newValue.rawValue, forKey: Keys.appearanceMode) }
    }
}
