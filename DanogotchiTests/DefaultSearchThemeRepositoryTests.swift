@testable import Danogotchi
import Foundation
import Testing

/// 실제 ApiClient·라우터·DTO를 거쳐 엔티티가 되는지 본다 — 서버만 StubURLProtocol로 대신한다
/// 테스트들이 같은 host에 가짜 응답을 등록하므로 차례로 돈다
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
            // 로컬 Secrets 도메인이 /로 끝나면 경로가 //search/photos가 된다
            #expect(url.path.hasSuffix("/search/photos"), Comment(rawValue: url.path))
            let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
            #expect(items.contains(URLQueryItem(name: "query", value: "sea")))
            #expect(items.contains(URLQueryItem(name: "page", value: "2")))
            return (200, Data(json.utf8))
        }
        defer { stub.cleanup() }

        let result = try await DefaultSearchThemeRepository(apiClient: stub.client).searchPhotos(query: "sea", page: 2)

        #expect(result.total == 42)
        #expect(result.totalPages == 3)
        let photo = try #require(result.results.first)
        #expect(photo.id == "abc")
        #expect(photo.width == 4000)
        #expect(photo.height == 6000)
        #expect(photo.urls.raw == "https://images.example.test/raw")
        #expect(photo.urls.small == "https://images.example.test/small")
    }

    @Test func unauthorizedResponseThrowsUnauthorized() async throws {
        let stub = try makeStubbedApiClient(baseURL: APIConfig.Unsplash.baseURL) { _ in (401, Data()) }
        defer { stub.cleanup() }
        do {
            _ = try await DefaultSearchThemeRepository(apiClient: stub.client).searchPhotos(query: "sea", page: 1)
            Issue.record("Expected failure")
        } catch NetworkError.unauthorized {
        } catch { Issue.record("Unexpected error: \(error)") }
    }

    @Test func malformedResponseThrowsDecodingError() async throws {
        let stub = try makeStubbedApiClient(baseURL: APIConfig.Unsplash.baseURL) { _ in (200, Data(#"{"total":1}"#.utf8)) }
        defer { stub.cleanup() }
        do {
            _ = try await DefaultSearchThemeRepository(apiClient: stub.client).searchPhotos(query: "sea", page: 1)
            Issue.record("Expected failure")
        } catch NetworkError.decoding {
        } catch { Issue.record("Unexpected error: \(error)") }
    }
}
