#if DEBUG
    import Domain
    import Foundation
    import IssueReporting

    struct MockWeatherRepository: WeatherRepository {
        var fetchCurrentWeatherHandler: @Sendable (Double, Double) async throws -> CurrentWeather = { _, _ in
            reportIssue("WeatherRepository.fetchCurrentWeather is unimplemented")
            throw UnimplementedError()
        }

        func fetchCurrentWeather(lat: Double, lon: Double) async throws -> CurrentWeather {
            try await fetchCurrentWeatherHandler(lat, lon)
        }
    }
#endif
