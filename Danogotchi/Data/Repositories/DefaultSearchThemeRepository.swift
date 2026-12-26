import Core
import Domain
import Foundation

public final class DefaultSearchThemeRepository {
    private let apiClient: ApiClient

    public init(apiClient: ApiClient) {
        self.apiClient = apiClient
    }
}

extension DefaultSearchThemeRepository: SearchThemeRepository {
    public func searchPhotos(query: String, page: Int) async throws -> ThemePhotoPage {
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
