import Foundation

public protocol WeatherRepository: Sendable {
    func fetchCurrentWeather(lat: Double, lon: Double) async throws -> CurrentWeather
}
