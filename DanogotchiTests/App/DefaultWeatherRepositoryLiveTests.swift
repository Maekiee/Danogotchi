@testable import Core
@testable import Data
@testable import Domain
import Foundation
import Testing

/// 실제 날씨 API 응답이 아직 DTO로 디코딩되는지 본다
@Suite(.enabled(if: ProcessInfo.processInfo.environment["LIVE_TESTS"] == "1", "LIVE_TESTS=1일 때만 실제 서버를 호출한다"), .tags(.live))
final class DefaultWeatherRepositoryLiveTests {
    @Test func currentWeatherForSeoulDecodes() async throws {
        let weather = try await DefaultWeatherRepository(apiClient: DefaultApiClient())
            .fetchCurrentWeather(lat: 37.5665, lon: 126.978)

        #expect(!weather.cityName.isEmpty)
        #expect(!weather.description.isEmpty)
        #expect((-60...60).contains(weather.temperature), "섭씨(units=metric)가 아니다: \(weather.temperature)")
    }
}
