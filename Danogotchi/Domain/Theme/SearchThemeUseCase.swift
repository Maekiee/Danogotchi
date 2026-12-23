import Foundation

protocol SearchThemeUseCase: Sendable {
    func execute(query: String, page: Int) async throws -> ThemePhotoPage
}

struct DefaultSearchThemeUseCase: SearchThemeUseCase {
    let repository: SearchThemeRepository

    func execute(query: String, page: Int) async throws -> ThemePhotoPage {
        try await repository.searchPhotos(query: query, page: page)
    }
}
