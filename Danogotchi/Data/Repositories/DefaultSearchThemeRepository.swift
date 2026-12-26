import Domain
import Foundation

final class DefaultSearchThemeRepository {
    private let apiClient: ApiClient

    init(apiClient: ApiClient) {
        self.apiClient = apiClient
    }
}

extension DefaultSearchThemeRepository: SearchThemeRepository {
    func searchPhotos(query: String, page: Int) async throws -> ThemePhotoPage {
        do {
            return try await apiClient.request(
                UnsplashApiRouter.searchPhoto(query: query, page: page),
                responseType: SearchPhotoDTO.self
            ).toDomain()
        } catch {
            throw DomainError.network(underlying: error)
        }
    }
}
