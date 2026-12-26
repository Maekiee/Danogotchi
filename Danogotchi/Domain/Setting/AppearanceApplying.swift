import Foundation

@MainActor
public protocol AppearanceApplying: Sendable {
    /// 앱 전체에 화면 모드 적용
    func apply(_ mode: AppearanceMode)
}
