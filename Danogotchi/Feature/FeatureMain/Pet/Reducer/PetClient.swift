import ComposableArchitecture
import Domain
import Foundation
import OSLog
import Util

/// 펫 조회·조작은 viewContext로 정산·저장하므로 메인에서 실행
@DependencyClient
public struct PetClient: Sendable {
    var fetchInfo: @MainActor @Sendable () throws -> PetStatus?
    var care: @MainActor @Sendable (_ stat: PetCareStat) throws -> PetActionResult?
    var levelUp: @MainActor @Sendable () throws -> PetActionResult?
    var adjustLevel: @MainActor @Sendable (_ delta: Int) throws -> PetActionResult?
    var revive: @MainActor @Sendable () throws -> PetActionResult?
    public var fetchWeather: @Sendable () async throws -> WeatherType
    var reportError: @Sendable (Error) -> Void
}

extension PetClient: TestDependencyKey {
    public static let testValue = Self()
}

extension PetClient {
    public static func live(
        fetchPetStateUseCase: FetchPetStateUseCase,
        carePetUseCase: CarePetUseCase,
        levelUpPetUseCase: LevelUpPetUseCase,
        adjustPetLevelUseCase: AdjustPetLevelUseCase,
        revivePetUseCase: RevivePetUseCase,
        makeFetchCurrentWeatherUseCase: @escaping @MainActor @Sendable () -> FetchCurrentWeatherUseCase,
        reportError: @escaping @Sendable (Error) -> Void
    ) -> Self {
        Self(
            fetchInfo: { try fetchPetStateUseCase.execute() },
            care: { try carePetUseCase.execute(stat: $0) },
            levelUp: { try levelUpPetUseCase.execute() },
            adjustLevel: { try adjustPetLevelUseCase.execute(delta: $0) },
            revive: { try revivePetUseCase.execute() },
            fetchWeather: {
                let weather = try await makeFetchCurrentWeatherUseCase().execute()
                AppLogger.network.debug("""
                현재 날씨 — 도시=\(weather.cityName, privacy: .public), \
                종류=\(String(describing: weather.weatherType), privacy: .public), \
                기온=\(weather.temperature, privacy: .public)℃, \
                체감=\(weather.feelsLike, privacy: .public)℃, \
                습도=\(weather.humidity, privacy: .public)%, \
                상태=\(weather.description, privacy: .public)
                """)
                return weather.weatherType
            },
            reportError: reportError
        )
    }
}

extension DependencyValues {
    public var petClient: PetClient {
        get { self[PetClient.self] }
        set { self[PetClient.self] = newValue }
    }
}
