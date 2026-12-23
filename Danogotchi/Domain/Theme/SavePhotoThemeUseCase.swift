import Foundation

@MainActor
protocol SavePhotoThemeUseCase: Sendable {
    /// 사진첩 이미지의 선택 영역을 배경 테마로 저장
    func execute(imageData: Data, crop: PhotoThemeCrop) async throws
}

struct DefaultSavePhotoThemeUseCase: SavePhotoThemeUseCase {
    let themeImageRepository: ThemeImageRepository
    let analytics: AnalyticsTracking

    func execute(imageData: Data, crop: PhotoThemeCrop) async throws {
        try await themeImageRepository.replace(imageData: imageData, crop: crop)
        analytics.track(.themeSaved(source: .photo))
    }
}
