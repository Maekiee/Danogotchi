import Foundation

@MainActor
protocol SavePhotoThemeUseCase: Sendable {
    /// 사진첩 이미지의 선택 영역을 배경 테마로 저장
    func execute(imageData: Data, crop: PhotoThemeCrop) async throws
}

final class DefaultSavePhotoThemeUseCase: SavePhotoThemeUseCase {
    private let themeImageRepository: ThemeImageRepository
    private let analytics: AnalyticsTracking

    init(themeImageRepository: ThemeImageRepository, analytics: AnalyticsTracking) {
        self.themeImageRepository = themeImageRepository
        self.analytics = analytics
    }

    func execute(imageData: Data, crop: PhotoThemeCrop) async throws {
        try await themeImageRepository.replace(imageData: imageData, crop: crop)
        analytics.track(.themeSaved(source: .photo))
    }
}
