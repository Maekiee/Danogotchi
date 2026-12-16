import ComposableArchitecture
import Foundation
import OSLog

/// 펫 조회·조작은 viewContext로 정산·저장하므로 메인에서 실행
@DependencyClient
struct PetClient {
    /// 펫이 없으면 nil
    var fetchInfo: @MainActor @Sendable () throws -> PetDisplayInfo?
    var care: @MainActor @Sendable (_ stat: PetCareStat) throws -> PetActionResult?
    var levelUp: @MainActor @Sendable () throws -> PetActionResult?
    var adjustLevel: @MainActor @Sendable (_ delta: Int) throws -> PetActionResult?
    var revive: @MainActor @Sendable () throws -> PetActionResult?
    var fetchWeather: @Sendable () async throws -> WeatherType
    var reportError: @Sendable (Error) -> Void
}

extension PetClient: TestDependencyKey {
    static let testValue = Self()
}

extension PetClient {
    static func live(
        fetchPetStateUseCase: FetchPetStateUseCase,
        carePetUseCase: CarePetUseCase,
        levelUpPetUseCase: LevelUpPetUseCase,
        adjustPetLevelUseCase: AdjustPetLevelUseCase,
        revivePetUseCase: RevivePetUseCase,
        // 요청마다 새로 만든다 — 위치 요청이 끝나기 전에 화면을 다시 열어도 앞 요청과 겹치지 않는다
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
                let weather = try await makeFetchCurrentWeatherUseCase().getWeather()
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
    var petClient: PetClient {
        get { self[PetClient.self] }
        set { self[PetClient.self] = newValue }
    }
}
