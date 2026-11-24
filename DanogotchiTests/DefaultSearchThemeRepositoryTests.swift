import Foundation
import XCTest
@testable import Danogotchi

/// 실제 ApiClient·라우터·DTO를 거쳐 엔티티가 되는지 본다 — 서버만 StubURLProtocol로 대신한다
final class DefaultSearchThemeRepositoryTests: XCTestCase {
    func test_searchPhotosSendsQueryAndPageAndMapsResponse() async throws {
        let json = """
        {"total":42,"total_pages":3,"results":[
          {"id":"abc","width":4000,"height":6000,
           "urls":{"raw":"https://images.example.test/raw","small":"https://images.example.test/small",
                   "full":"https://images.example.test/full","regular":"https://images.example.test/regular",
                   "thumb":"https://images.example.test/thumb"}}]}
        """
        let stub = try makeStubbedApiClient(baseURL: APIConfig.Unsplash.baseURL) { request in
            let url = try XCTUnwrap(request.url)
            // 로컬 Secrets 도메인이 /로 끝나면 경로가 //search/photos가 된다
            XCTAssertTrue(url.path.hasSuffix("/search/photos"), url.path)
            let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
            XCTAssertTrue(items.contains(URLQueryItem(name: "query", value: "sea")))
            XCTAssertTrue(items.contains(URLQueryItem(name: "page", value: "2")))
            return (200, Data(json.utf8))
        }
        defer { stub.cleanup() }

        let result = try await DefaultSearchThemeRepository(apiClient: stub.client).searchPhotos(query: "sea", page: 2)

        XCTAssertEqual(result.total, 42)
        XCTAssertEqual(result.totalPages, 3)
        let photo = try XCTUnwrap(result.results.first)
        XCTAssertEqual(photo.id, "abc")
        XCTAssertEqual(photo.width, 4000)
        XCTAssertEqual(photo.height, 6000)
        XCTAssertEqual(photo.urls.raw, "https://images.example.test/raw")
        XCTAssertEqual(photo.urls.small, "https://images.example.test/small")
    }

    func test_unauthorizedResponseThrowsUnauthorized() async throws {
        let stub = try makeStubbedApiClient(baseURL: APIConfig.Unsplash.baseURL) { _ in (401, Data()) }
        defer { stub.cleanup() }
        do {
            _ = try await DefaultSearchThemeRepository(apiClient: stub.client).searchPhotos(query: "sea", page: 1)
            XCTFail("Expected failure")
        } catch NetworkError.unauthorized {
        } catch { XCTFail("Unexpected error: \(error)") }
    }

    func test_malformedResponseThrowsDecodingError() async throws {
        let stub = try makeStubbedApiClient(baseURL: APIConfig.Unsplash.baseURL) { _ in (200, Data(#"{"total":1}"#.utf8)) }
        defer { stub.cleanup() }
        do {
            _ = try await DefaultSearchThemeRepository(apiClient: stub.client).searchPhotos(query: "sea", page: 1)
            XCTFail("Expected failure")
        } catch NetworkError.decoding {
        } catch { XCTFail("Unexpected error: \(error)") }
    }
}
