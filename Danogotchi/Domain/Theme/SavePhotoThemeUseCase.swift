import Foundation

protocol SavePhotoThemeUseCase {
    /// 사진첩 이미지의 선택 영역을 배경 테마로 저장
    func execute(imageData: Data, crop: PhotoThemeCrop) async throws
}

final class DefaultSavePhotoThemeUseCase: SavePhotoThemeUseCase {
    private let themeImageRepository: ThemeImageRepository

    init(themeImageRepository: ThemeImageRepository) {
        self.themeImageRepository = themeImageRepository
    }

    func execute(imageData: Data, crop: PhotoThemeCrop) async throws {
        try await themeImageRepository.replace(imageData: imageData, crop: crop)
    }
}
