@testable import Danogotchi
@testable import Domain
import Foundation
import Testing

final class CurrentWeatherDTOTests {
    @Test func decodesSnakeCaseAndMapsFirstConditionToDomain() throws {
        let json = """
        {"name":"Seoul",
         "weather":[{"id":501,"main":"Rain","description":"moderate rain","icon":"10d"},
                    {"id":800,"main":"Clear","description":"clear sky","icon":"01d"}],
         "main":{"temp":21.5,"feels_like":20.1,"humidity":64}}
        """
        let dto = try JSONDecoder().decode(CurrentWeatherDTO.self, from: Data(json.utf8))
        #expect(dto.main.feelsLike == 20.1)

        let weather = dto.toDomain()
        #expect(weather.cityName == "Seoul")
        #expect(weather.temperature == 21.5)
        #expect(weather.feelsLike == 20.1)
        #expect(weather.humidity == 64)
        #expect(weather.weatherType == .rain)
        #expect(weather.description == "moderate rain")
    }

    @Test func missingConditionFallsBackToClearAndEmptyStrings() throws {
        let json = #"{"name":"Nowhere","weather":[],"main":{"temp":0,"feels_like":-1,"humidity":10}}"#
        let weather = try JSONDecoder().decode(CurrentWeatherDTO.self, from: Data(json.utf8)).toDomain()
        #expect(weather.weatherType == .clear)
        #expect(weather.description.isEmpty)
    }

    @Test func weatherTypeMapsOpenWeatherIdRanges() {
        let expectations: [(Int, WeatherType)] = [
            (199, .clear), (200, .thunderstorm), (232, .thunderstorm), (233, .clear),
            (300, .drizzle), (321, .drizzle), (400, .clear),
            (500, .rain), (531, .rain), (532, .clear),
            (600, .snow), (622, .snow), (623, .clear),
            (700, .atmosphere), (781, .atmosphere), (782, .clear),
            (800, .clear), (801, .clouds), (804, .clouds), (805, .clear)
        ]
        for (id, type) in expectations {
            #expect(WeatherConditionDTO(id: id, main: "", description: "").toDomain() == type, "id \(id)")
        }
    }
}
