import Foundation

protocol SearchThemeRepository: Sendable {
    func searchPhotos(query: String, page: Int) async throws -> SearchPhotoEntity
}
