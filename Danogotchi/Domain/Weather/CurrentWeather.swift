import Foundation

public struct CurrentWeather: Sendable {
    public let cityName: String
    public let temperature: Double
    public let feelsLike: Double
    public let humidity: Int
    public let weatherType: WeatherType
    public let description: String

    public init(cityName: String, temperature: Double, feelsLike: Double, humidity: Int, weatherType: WeatherType, description: String) {
        self.cityName = cityName
        self.temperature = temperature
        self.feelsLike = feelsLike
        self.humidity = humidity
        self.weatherType = weatherType
        self.description = description
    }
}
