@testable import Core
@testable import Data
@testable import Domain
import Foundation
import Testing

/// 실제 ApiClient·라우터·DTO를 거쳐 도메인 값이 되는지 본다 — 서버만 StubURLProtocol로 대신한다
@Suite(.serialized, .tags(.integration))
final class DefaultSearchThemeRepositoryTests {
    @Test func searchPhotosSendsQueryAndPageAndMapsResponse() async throws {
        let json = """
        {"total":42,"total_pages":3,"results":[
          {"id":"abc","width":4000,"height":6000,
           "urls":{"raw":"https://images.example.test/raw","small":"https://images.example.test/small",
                   "full":"https://images.example.test/full","regular":"https://images.example.test/regular",
                   "thumb":"https://images.example.test/thumb"}}]}
        """
        let stub = try makeStubbedApiClient(baseURL: APIConfig.Unsplash.baseURL) { request in
            let url = try #require(request.url)
            #expect(url.path.hasSuffix("/search/photos"), "\(url.path)")
            let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
            #expect(items.contains(URLQueryItem(name: "query", value: "sea")))
            #expect(items.contains(URLQueryItem(name: "page", value: "2")))
            return (200, Data(json.utf8))
        }
        defer { stub.cleanup() }

        let result = try await DefaultSearchThemeRepository(apiClient: stub.client).searchPhotos(query: "sea", page: 2)

        #expect(result == ThemePhotoPage(total: 42, photos: [ThemePhoto(
            id: "abc", width: 4000, height: 6000,
            rawURL: "https://images.example.test/raw", smallURL: "https://images.example.test/small"
        )]))
    }

    @Test func unauthorizedResponseThrowsUnauthorized() async throws {
        let stub = try makeStubbedApiClient(baseURL: APIConfig.Unsplash.baseURL) { _ in (401, Data()) }
        defer { stub.cleanup() }
        do {
            _ = try await DefaultSearchThemeRepository(apiClient: stub.client).searchPhotos(query: "sea", page: 1)
            Issue.record("Expected failure")
        } catch DomainError.network(underlying: NetworkError.unauthorized) {
        } catch { Issue.record("Unexpected error: \(error)") }
    }

    @Test func malformedResponseThrowsDecodingError() async throws {
        let stub = try makeStubbedApiClient(baseURL: APIConfig.Unsplash.baseURL) { _ in (200, Data(#"{"total":1}"#.utf8)) }
        defer { stub.cleanup() }
        do {
            _ = try await DefaultSearchThemeRepository(apiClient: stub.client).searchPhotos(query: "sea", page: 1)
            Issue.record("Expected failure")
        } catch DomainError.network(underlying: NetworkError.decoding) {
        } catch { Issue.record("Unexpected error: \(error)") }
    }
}
