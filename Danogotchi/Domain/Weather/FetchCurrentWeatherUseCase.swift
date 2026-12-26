import Foundation

@MainActor
public protocol FetchCurrentWeatherUseCase: Sendable {
    /// 현재 위치의 날씨 조회
    func execute() async throws -> CurrentWeather
}

public struct DefaultFetchCurrentWeatherUseCase: FetchCurrentWeatherUseCase {
    let locationProvider: LocationProviding
    let weatherRepository: WeatherRepository

    public init(locationProvider: LocationProviding, weatherRepository: WeatherRepository) {
        self.locationProvider = locationProvider
        self.weatherRepository = weatherRepository
    }

    public func execute() async throws -> CurrentWeather {
        let coordinate = try await locationProvider.currentCoordinate()
        return try await weatherRepository.fetchCurrentWeather(
            lat: coordinate.latitude,
            lon: coordinate.longitude
        )
    }
}
