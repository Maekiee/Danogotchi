import Foundation

protocol SaveThemeUseCase {
    /// 선택한 테마 이미지를 내려받아 저장
    func execute(rawUrl: String) async throws
}

final class DefaultSaveThemeUseCase: SaveThemeUseCase {
    private let themeImageRepository: ThemeImageRepository

    init(themeImageRepository: ThemeImageRepository) {
        self.themeImageRepository = themeImageRepository
    }

    func execute(rawUrl: String) async throws {
        try await themeImageRepository.replace(rawUrl: rawUrl)
    }
}
