@testable import Danogotchi
import Foundation
import Testing

final class ApiRouterTests {
    @Test func weatherRouterBuildsCurrentWeatherQuery() throws {
        let router = WeatherApiRouter.currentWeather(lat: 37.5665, lon: 126.978)

        #expect(router.baseURL == APIConfig.Weather.baseURL)
        #expect(router.path == "/weather")
        #expect(router.method == .get)
        #expect(router.body == nil)

        let query = try queryDictionary(router.queryItems)
        #expect(query["lat"] == "37.5665")
        #expect(query["lon"] == "126.978")
        #expect(query["units"] == "metric")
        #expect(query["lang"] == "kr")
        #expect(query["appid"] == APIConfig.Weather.apiKey)
        #expect(query.count == 5)
    }

    @Test func unsplashRouterBuildsSearchQueryAndAuthHeader() throws {
        let router = UnsplashApiRouter.searchPhoto(query: "sea & sky", page: 3)

        #expect(router.baseURL == APIConfig.Unsplash.baseURL)
        #expect(router.path == "/search/photos")
        #expect(router.method == .get)

        let query = try queryDictionary(router.queryItems)
        #expect(query["query"] == "sea & sky")
        #expect(query["page"] == "3")
        #expect(query["per_page"] == "20")
        #expect(query["order_by"] == "relevant")
        #expect(query.count == 4)

        #expect(router.headers["Content-Type"] == "application/json")
        #expect(router.headers["Authorization"]?.hasPrefix("Client-ID ") == true)
    }

    @Test func routersProduceValidURLsWithEncodedQuery() throws {
        let router = UnsplashApiRouter.searchPhoto(query: "cat & dog 한글", page: 1)
        var components = try #require(URLComponents(string: router.baseURL + router.path))
        components.queryItems = router.queryItems
        let url = try #require(components.url)

        // 도메인은 Secrets에서 오므로 값 자체는 보지 않고 host·path가 라우터 구성대로 이어졌는지만 본다
        #expect(url.host == URL(string: router.baseURL)?.host)
        #expect(url.path.hasSuffix(router.path), Comment(rawValue: url.path))
        #expect(URLComponents(url: url, resolvingAgainstBaseURL: false)?
            .queryItems?.first { $0.name == "query" }?.value == "cat & dog 한글")
    }

    private func queryDictionary(_ items: [URLQueryItem]?) throws -> [String: String] {
        let items = try #require(items)
        return Dictionary(uniqueKeysWithValues: items.map { ($0.name, $0.value ?? "") })
    }
}
