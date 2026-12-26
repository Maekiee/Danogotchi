import Foundation

/// 앱 화면 모드, rawValue 변경 금지, 선언 순서 = 설정 화면 순서
public enum AppearanceMode: Int, CaseIterable, Sendable {
    case system
    case light
    case dark
}
