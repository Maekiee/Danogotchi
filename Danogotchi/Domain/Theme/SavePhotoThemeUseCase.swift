import Foundation

@MainActor
public protocol SavePhotoThemeUseCase: Sendable {
    /// 사진첩 이미지의 선택 영역을 배경 테마로 저장
    func execute(imageData: Data, crop: PhotoThemeCrop) async throws
}

public struct DefaultSavePhotoThemeUseCase: SavePhotoThemeUseCase {
    let themeImageRepository: ThemeImageRepository
    let analytics: AnalyticsTracking

    public init(themeImageRepository: ThemeImageRepository, analytics: AnalyticsTracking) {
        self.themeImageRepository = themeImageRepository
        self.analytics = analytics
    }

    public func execute(imageData: Data, crop: PhotoThemeCrop) async throws {
        try await themeImageRepository.replace(imageData: imageData, crop: crop)
        analytics.track(.themeSaved(source: .photo))
    }
}
