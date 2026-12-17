import Foundation

@MainActor
protocol SaveThemeUseCase: Sendable {
    /// 선택한 테마 이미지를 내려받아 저장
    func execute(rawUrl: String) async throws
}

final class DefaultSaveThemeUseCase: SaveThemeUseCase {
    private let themeImageRepository: ThemeImageRepository
    private let analytics: AnalyticsTracking

    init(themeImageRepository: ThemeImageRepository, analytics: AnalyticsTracking) {
        self.themeImageRepository = themeImageRepository
        self.analytics = analytics
    }

    func execute(rawUrl: String) async throws {
        try await themeImageRepository.replace(rawUrl: rawUrl)
        analytics.track(.themeSaved(source: .search))
    }
}
