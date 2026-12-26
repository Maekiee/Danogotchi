import Foundation

/// 기기에 저장되는 사용자 설정, 테마 파일명 변경은 스트림으로 전달
public protocol UserSettingsRepository: AnyObject, Sendable {
    var currentThemeUrl: String? { get set }
    var currentThemeImageFileName: String? { get set }
    var isStudyReminderEnabled: Bool { get set }
    var appearanceMode: AppearanceMode { get set }
    var themeImageFileNameChanges: AsyncStream<String?> { get }
}

extension UserSettingsRepository {
    var hasSelectedTheme: Bool {
        currentThemeImageFileName != nil || currentThemeUrl != nil
    }
}
