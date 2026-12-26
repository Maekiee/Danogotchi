import Foundation

@MainActor
public protocol SaveThemeUseCase: Sendable {
    /// 선택한 테마 이미지를 내려받아 저장
    func execute(rawUrl: String) async throws
}

public struct DefaultSaveThemeUseCase: SaveThemeUseCase {
    let themeImageRepository: ThemeImageRepository
    let analytics: AnalyticsTracking

    public init(themeImageRepository: ThemeImageRepository, analytics: AnalyticsTracking) {
        self.themeImageRepository = themeImageRepository
        self.analytics = analytics
    }

    public func execute(rawUrl: String) async throws {
        try await themeImageRepository.replace(rawUrl: rawUrl)
        analytics.track(.themeSaved(source: .search))
    }
}
