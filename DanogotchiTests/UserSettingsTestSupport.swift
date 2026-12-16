import ComposableArchitecture
@testable import Danogotchi
import Foundation

final class TestUserSettings: UserSettingsRepository {
    private struct Values {
        var themeUrl: String?
        var themeImageFileName: String?
        var isStudyReminderEnabled = true
        var appearanceMode: AppearanceMode = .system
        var willPublishFileName: (@Sendable (String?) -> Void)?
    }

    private let values = LockIsolated(Values())
    private let fileNames = AsyncBroadcaster<String?>()

    var currentThemeUrl: String? {
        get { values.themeUrl }
        set { values.withValue { $0.themeUrl = newValue } }
    }

    var isStudyReminderEnabled: Bool {
        get { values.isStudyReminderEnabled }
        set { values.withValue { $0.isStudyReminderEnabled = newValue } }
    }

    var appearanceMode: AppearanceMode {
        get { values.appearanceMode }
        set { values.withValue { $0.appearanceMode = newValue } }
    }

    /// 파일명이 바뀐 직후, 구독자에게 알리기 전에 호출된다 — 저장 순서를 검사할 때 쓴다
    var willPublishFileName: (@Sendable (String?) -> Void)? {
        get { values.willPublishFileName }
        set { values.withValue { $0.willPublishFileName = newValue } }
    }

    var currentThemeImageFileName: String? {
        get { values.themeImageFileName }
        set {
            values.withValue { $0.themeImageFileName = newValue }
            willPublishFileName?(newValue)
            fileNames.send(newValue)
        }
    }

    var themeImageFileNameChanges: AsyncStream<String?> {
        fileNames.stream(current: { self.currentThemeImageFileName })
    }
}
