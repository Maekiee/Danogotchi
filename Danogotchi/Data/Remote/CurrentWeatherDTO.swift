import Domain
import Foundation

struct CurrentWeatherDTO: Decodable {
    let name: String
    let weather: [WeatherConditionDTO]
    let main: MainWeatherDTO
}

struct WeatherConditionDTO: Decodable {
    let id: Int
    let main: String
    let description: String
}

struct MainWeatherDTO: Decodable {
    let temp: Double
    let feelsLike: Double
    let humidity: Int

    enum CodingKeys: String, CodingKey {
        case temp, humidity
        case feelsLike = "feels_like"
    }
}

extension CurrentWeatherDTO {
    func toDomain() -> CurrentWeather {
        let condition = weather.first
        return CurrentWeather(
            cityName: name,
            temperature: main.temp,
            feelsLike: main.feelsLike,
            humidity: main.humidity,
            weatherType: condition?.toDomain() ?? .clear,
            description: condition?.description ?? ""
        )
    }
}

extension WeatherConditionDTO {
    /// OpenWeather 상태 코드 변환, 모르는 코드는 맑음
    func toDomain() -> WeatherType {
        switch id {
        case 200...232: .thunderstorm
        case 300...321: .drizzle
        case 500...531: .rain
        case 600...622: .snow
        case 700...781: .atmosphere
        case 801...804: .clouds
        default: .clear
        }
    }
}
