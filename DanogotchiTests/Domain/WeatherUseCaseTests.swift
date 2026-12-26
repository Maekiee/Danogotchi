import ConcurrencyExtras
@testable import Domain
@testable import DomainTesting
import Foundation
import Testing

@MainActor
final class WeatherUseCaseTests {
    private let location = MockLocationProviding(currentCoordinateHandler: { Coordinate(latitude: 37.5, longitude: 127) })

    @Test func coordinatesArePassedToWeatherRepository() async throws {
        let requested = LockIsolated<[Double]>([])
        let repository = MockWeatherRepository(fetchCurrentWeatherHandler: { lat, lon in
            requested.setValue([lat, lon])
            return CurrentWeather(
                cityName: "Test City", temperature: 20, feelsLike: 19, humidity: 50,
                weatherType: .clear, description: "clear"
            )
        })

        let weather = try await DefaultFetchCurrentWeatherUseCase(
            locationProvider: location, weatherRepository: repository
        ).execute()

        #expect(requested.value == [37.5, 127])
        #expect(weather.cityName == "Test City")
    }

    @Test func locationFailureStopsBeforeWeatherRequest() async {
        let useCase = DefaultFetchCurrentWeatherUseCase(
            locationProvider: MockLocationProviding(currentCoordinateHandler: { throw LocationError.permissionDenied }),
            weatherRepository: MockWeatherRepository()
        )
        await #expect(throws: LocationError.permissionDenied) { _ = try await useCase.execute() }
    }

    @Test func weatherFailureIsPropagated() async {
        let useCase = DefaultFetchCurrentWeatherUseCase(
            locationProvider: location,
            weatherRepository: MockWeatherRepository(fetchCurrentWeatherHandler: { _, _ in throw URLError(.timedOut) })
        )
        await #expect(throws: URLError(.timedOut)) { _ = try await useCase.execute() }
    }
}
