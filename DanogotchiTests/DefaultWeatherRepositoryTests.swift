@testable import Danogotchi
import Foundation
import XCTest

/// 실제 ApiClient·라우터·DTO를 거쳐 엔티티가 되는지 본다 — 서버만 StubURLProtocol로 대신한다
final class DefaultWeatherRepositoryTests: XCTestCase {
    func test_fetchCurrentWeatherSendsCoordinateAndMapsResponse() async throws {
        let json = """
        {"name":"Seoul","weather":[{"id":601,"main":"Snow","description":"snow","icon":"13d"}],
         "main":{"temp":-2.5,"feels_like":-6.0,"humidity":70}}
        """
        let stub = try makeStubbedApiClient(baseURL: APIConfig.Weather.baseURL) { request in
            let url = try XCTUnwrap(request.url)
            XCTAssertTrue(url.path.hasSuffix("/weather"), url.path)
            let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
            XCTAssertTrue(items.contains(URLQueryItem(name: "lat", value: "37.5665")))
            XCTAssertTrue(items.contains(URLQueryItem(name: "lon", value: "126.978")))
            return (200, Data(json.utf8))
        }
        defer { stub.cleanup() }

        let weather = try await DefaultWeatherRepository(apiClient: stub.client).fetchCurrentWeather(lat: 37.5665, lon: 126.978)

        XCTAssertEqual(weather.cityName, "Seoul")
        XCTAssertEqual(weather.weatherType, .snow)
        XCTAssertEqual(weather.temperature, -2.5)
        XCTAssertEqual(weather.feelsLike, -6.0)
        XCTAssertEqual(weather.humidity, 70)
    }

    func test_serverErrorThrowsServiceUnavailable() async throws {
        let stub = try makeStubbedApiClient(baseURL: APIConfig.Weather.baseURL) { _ in (503, Data()) }
        defer { stub.cleanup() }
        do {
            _ = try await DefaultWeatherRepository(apiClient: stub.client).fetchCurrentWeather(lat: 0, lon: 0)
            XCTFail("Expected failure")
        } catch let NetworkError.serviceUnavailable(statusCode) {
            XCTAssertEqual(statusCode, 503)
        } catch { XCTFail("Unexpected error: \(error)") }
    }
}
