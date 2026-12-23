import Foundation

@MainActor
protocol FetchCurrentWeatherUseCase: Sendable {
    /// 현재 위치의 날씨 조회
    func execute() async throws -> CurrentWeather
}

struct DefaultFetchCurrentWeatherUseCase: FetchCurrentWeatherUseCase {
    let locationProvider: LocationProviding
    let weatherRepository: WeatherRepository

    func execute() async throws -> CurrentWeather {
        let coordinate = try await locationProvider.currentCoordinate()
        return try await weatherRepository.fetchCurrentWeather(
            lat: coordinate.latitude,
            lon: coordinate.longitude
        )
    }
}
