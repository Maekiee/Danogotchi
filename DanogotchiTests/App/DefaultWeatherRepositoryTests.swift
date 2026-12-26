@testable import Core
@testable import Data
@testable import Domain
import Foundation
import Testing

/// 실제 ApiClient·라우터·DTO를 거쳐 도메인 값이 되는지 본다 — 서버만 StubURLProtocol로 대신한다
@Suite(.serialized, .tags(.integration))
final class DefaultWeatherRepositoryTests {
    @Test func fetchCurrentWeatherSendsCoordinateAndMapsResponse() async throws {
        let json = """
        {"name":"Seoul","weather":[{"id":601,"main":"Snow","description":"snow","icon":"13d"}],
         "main":{"temp":-2.5,"feels_like":-6.0,"humidity":70}}
        """
        let stub = try makeStubbedApiClient(baseURL: APIConfig.Weather.baseURL) { request in
            let url = try #require(request.url)
            #expect(url.path.hasSuffix("/weather"), "\(url.path)")
            let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
            #expect(items.contains(URLQueryItem(name: "lat", value: "37.5665")))
            #expect(items.contains(URLQueryItem(name: "lon", value: "126.978")))
            return (200, Data(json.utf8))
        }
        defer { stub.cleanup() }

        let weather = try await DefaultWeatherRepository(apiClient: stub.client).fetchCurrentWeather(lat: 37.5665, lon: 126.978)

        #expect(weather.cityName == "Seoul")
        #expect(weather.weatherType == .snow)
        #expect(weather.temperature == -2.5)
        #expect(weather.feelsLike == -6.0)
        #expect(weather.humidity == 70)
    }

    @Test func serverErrorThrowsServiceUnavailable() async throws {
        let stub = try makeStubbedApiClient(baseURL: APIConfig.Weather.baseURL) { _ in (503, Data()) }
        defer { stub.cleanup() }
        do {
            _ = try await DefaultWeatherRepository(apiClient: stub.client).fetchCurrentWeather(lat: 0, lon: 0)
            Issue.record("Expected failure")
        } catch let DomainError.network(underlying: NetworkError.serviceUnavailable(statusCode)) {
            #expect(statusCode == 503)
        } catch { Issue.record("Unexpected error: \(error)") }
    }
}
