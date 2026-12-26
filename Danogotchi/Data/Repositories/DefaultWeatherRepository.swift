import Core
import Domain
import Foundation

public final class DefaultWeatherRepository {
    private let apiClient: ApiClient

    public init(apiClient: ApiClient) {
        self.apiClient = apiClient
    }
}

extension DefaultWeatherRepository: WeatherRepository {
    public func fetchCurrentWeather(lat: Double, lon: Double) async throws -> CurrentWeather {
        do {
            return try await apiClient.request(
                WeatherApiRouter.currentWeather(lat: lat, lon: lon),
                responseType: CurrentWeatherDTO.self
            ).toDomain()
        } catch {
            throw DomainError.network(underlying: error)
        }
    }
}
