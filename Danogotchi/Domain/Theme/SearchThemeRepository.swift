import Foundation

public protocol SearchThemeRepository: Sendable {
    func searchPhotos(query: String, page: Int) async throws -> ThemePhotoPage
}
