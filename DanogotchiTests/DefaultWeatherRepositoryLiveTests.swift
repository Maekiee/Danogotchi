import Foundation
import XCTest
@testable import Danogotchi

/// 실제 날씨 API 응답이 아직 DTO로 디코딩되는지 본다
/// 실행: TEST_RUNNER_LIVE_TESTS=1 xcodebuild … test -only-testing:DanogotchiTests/DefaultWeatherRepositoryLiveTests
final class DefaultWeatherRepositoryLiveTests: XCTestCase {
    override func setUpWithError() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["LIVE_TESTS"] == "1", "LIVE_TESTS=1일 때만 실제 서버를 호출한다")
    }

    func test_live_currentWeatherForSeoulDecodes() async throws {
        let weather = try await DefaultWeatherRepository(apiClient: DefaultApiClient())
            .fetchCurrentWeather(lat: 37.5665, lon: 126.978)

        XCTAssertFalse(weather.cityName.isEmpty)
        // 날씨 조건 배열이 비면 아이콘이 빈 문자열로 떨어진다 — 조건이 실제로 왔는지 본다
        XCTAssertFalse(weather.iconCode.isEmpty)
        XCTAssertTrue((-60...60).contains(weather.temperature), "섭씨(units=metric)가 아니다: \(weather.temperature)")
    }
}
