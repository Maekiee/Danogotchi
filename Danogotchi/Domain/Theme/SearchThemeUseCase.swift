import Foundation

public protocol SearchThemeUseCase: Sendable {
    func execute(query: String, page: Int) async throws -> ThemePhotoPage
}

public struct DefaultSearchThemeUseCase: SearchThemeUseCase {
    let repository: SearchThemeRepository

    public init(repository: SearchThemeRepository) {
        self.repository = repository
    }

    public func execute(query: String, page: Int) async throws -> ThemePhotoPage {
        try await repository.searchPhotos(query: query, page: page)
    }
}
