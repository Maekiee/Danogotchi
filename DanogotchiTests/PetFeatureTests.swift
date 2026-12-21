import ComposableArchitecture
import CoreData
@testable import Danogotchi
import Foundation
import Testing

@MainActor
final class PetFeatureTests {
    @Test func refreshLoadsSettledPetInfoWithoutToast() async throws {
        let environment = try PetTestEnvironment(pet: makePet(satiety: 50))
        let store = environment.makeStore()
        await store.send(.refresh) {
            $0.isWeatherLoading = true
        }
        await store.receive(\.infoResponse) {
            $0.info = try environment.storedInfo()
        }
        #expect(store.state.info?.pet.name == "테스트")
        #expect(abs((store.state.info?.pet.state.satiety ?? 0) - 50) <= 0.01)
        #expect(store.state.info?.mood == .hungry)
        #expect(store.state.toast == nil)
        await store.skipInFlightEffects()
    }

    @Test func missingPetShowsNothing() async throws {
        let environment = try PetTestEnvironment(pet: nil)
        let store = environment.makeStore()
        await store.send(.refresh) {
            $0.isWeatherLoading = true
        }
        await store.receive(\.infoResponse)
        for action: PetFeature.Action in [.careTapped(.satiety), .levelUpTapped, .levelDeltaTapped(1)] {
            await store.send(action)
            await store.receive(\.actionResponse)
        }
        await store.send(.reviveTapped) {
            $0.alert = .revive
        }
        await store.send(.alert(.presented(.reviveConfirmed))) {
            $0.alert = nil
        }
        await store.receive(\.actionResponse)
        #expect(store.state.info == nil)
        #expect(store.state.toast == nil)
        await store.skipInFlightEffects()
    }

    @Test func loadFailureShowsToastAndKeepsPreviousInfo() async throws {
        let environment = try PetTestEnvironment(pet: makePet())
        let store = environment.makeStore()
        await store.send(.refresh) {
            $0.isWeatherLoading = true
        }
        await store.receive(\.infoResponse) {
            $0.info = try environment.storedInfo()
        }
        let loaded = store.state.info
        environment.context.failsSave = true
        await store.send(.refresh)
        await store.receive(\.infoResponse) {
            $0.toast = String(localized: "상태를 불러오지 못했어요. 다시 시도해주세요.")
        }
        #expect(loaded != nil)
        #expect(store.state.info == loaded)
        #expect(environment.reportedErrors.value.isEmpty, "정산 저장 실패는 saveOrRollback이 이미 기록한다 — 화면에서 다시 보고하지 않는다")
        await store.skipInFlightEffects()
    }

    @Test func careRecoversStatAndPersistsWithoutToast() async throws {
        let environment = try PetTestEnvironment(pet: makePet(satiety: 50))
        let store = environment.makeStore()
        await store.send(.careTapped(.satiety))
        await store.receive(\.actionResponse) {
            $0.info = try environment.storedInfo()
        }
        #expect(abs((store.state.info?.pet.state.satiety ?? 0) - 75) <= 0.01)
        #expect(store.state.toast == nil)
        #expect(try abs((environment.repository.readPet()?.state.satiety ?? 0) - 75) <= 0.01)
    }

    /// 거절돼도 화면은 다시 그리고 이유를 알린다
    @Test func careOnFullStatRedrawsAndExplains() async throws {
        let environment = try PetTestEnvironment(pet: makePet(satiety: 100))
        let store = environment.makeStore()
        await store.send(.careTapped(.satiety))
        await store.receive(\.actionResponse) {
            $0.info = try environment.storedInfo()
            $0.toast = String(localized: "이미 충분해요")
        }
        #expect(store.state.info != nil)
    }

    @Test func careOnDeadPetRedrawsAndAsksToRevive() async throws {
        let environment = try PetTestEnvironment(pet: makePet(satiety: 50, hp: 0))
        let store = environment.makeStore()
        await store.send(.careTapped(.satiety))
        await store.receive(\.actionResponse) {
            $0.info = try environment.storedInfo()
            $0.toast = String(localized: "먼저 부활시켜 주세요")
        }
        #expect(abs((store.state.info?.pet.state.satiety ?? 0) - 50) <= 0.01)
    }

    @Test func levelUpWithoutExperienceRedrawsAndExplains() async throws {
        let environment = try PetTestEnvironment(pet: makePet(level: 2, experience: 0))
        let store = environment.makeStore()
        await store.send(.levelUpTapped)
        await store.receive(\.actionResponse) {
            $0.info = try environment.storedInfo()
            $0.toast = String(localized: "경험치가 부족해요")
        }
        #expect(store.state.info?.pet.level == 2)
    }

    @Test func reviveOnAlivePetRedrawsAndExplains() async throws {
        let environment = try PetTestEnvironment(pet: makePet())
        let store = environment.makeStore()
        await store.send(.reviveTapped) {
            $0.alert = .revive
        }
        await store.send(.alert(.presented(.reviveConfirmed))) {
            $0.alert = nil
        }
        await store.receive(\.actionResponse) {
            $0.info = try environment.storedInfo()
            $0.toast = String(localized: "아직 건강해요")
        }
        #expect(store.state.info != nil)
    }

    @Test func levelUpAppliesWhenExperienceIsEnough() async throws {
        let environment = try PetTestEnvironment(pet: makePet(level: 0, experience: 1000))
        let store = environment.makeStore()
        await store.send(.levelUpTapped)
        await store.receive(\.actionResponse) {
            $0.info = try environment.storedInfo()
        }
        #expect(store.state.info?.pet.level == 1)
        #expect(store.state.info?.pet.experience == 0)
        #expect(store.state.toast == nil)
    }

    /// 부활은 확인 알림을 거친다
    @Test func reviveAsksFirstAndRestoresDeadPetWhenConfirmed() async throws {
        let environment = try PetTestEnvironment(pet: makePet(satiety: 0, hydration: 0, fun: 0, cleanliness: 0, hp: 0))
        let store = environment.makeStore()
        await store.send(.reviveTapped) {
            $0.alert = .revive
        }
        #expect(store.state.info == nil)

        await store.send(.alert(.presented(.reviveConfirmed))) {
            $0.alert = nil
        }
        await store.receive(\.actionResponse) {
            $0.info = try environment.storedInfo()
        }
        #expect(abs((store.state.info?.pet.state.hp ?? 0) - PetState.maxHP) <= 0.01)
        #expect(abs((store.state.info?.pet.state.satiety ?? 0) - PetState.reviveFloor) <= 0.01)
        #expect(store.state.toast == nil)
    }

    @Test func levelDeltaMovesLevelWithinBounds() async throws {
        let environment = try PetTestEnvironment(pet: makePet(level: 0))
        let store = environment.makeStore()
        await store.send(.levelDeltaTapped(-1))
        await store.receive(\.actionResponse) {
            $0.info = try environment.storedInfo()
        }
        #expect(store.state.info?.pet.level == 0)
        await store.send(.levelDeltaTapped(1))
        await store.receive(\.actionResponse) {
            $0.info = try environment.storedInfo()
        }
        #expect(store.state.info?.pet.level == 1)
        await store.send(.levelDeltaTapped(Pet.maxLevel + 5))
        await store.receive(\.actionResponse) {
            $0.info = try environment.storedInfo()
        }
        #expect(store.state.info?.pet.level == Pet.maxLevel)
        #expect(store.state.toast == nil)
    }

    @Test func saveFailureShowsToastAndLeavesStoredPetUntouched() async throws {
        let environment = try PetTestEnvironment(pet: makePet(satiety: 50))
        let store = environment.makeStore()
        environment.context.failsSave = true
        await store.send(.careTapped(.satiety))
        await store.receive(\.actionResponse) {
            $0.toast = String(localized: "저장하지 못했어요. 다시 시도해주세요.")
        }
        #expect(store.state.info == nil)
        #expect(try abs((environment.repository.readPet()?.state.satiety ?? 0) - 50) <= 0.01)
    }

    @Test func weatherLoadsOncePerIntervalAndIgnoresReentryWhileLoading() async throws {
        let environment = try PetTestEnvironment(pet: nil)
        let store = environment.makeStore()
        await store.send(.refresh) {
            $0.isWeatherLoading = true
        }
        await store.receive(\.infoResponse)
        await store.send(.refresh)
        await store.receive(\.infoResponse)
        await waitUntil { environment.weather.calls == 1 }

        environment.weather.resume(with: .success(makeWeather(.rain)))
        await store.receive(\.weatherResponse) {
            $0.isWeatherLoading = false
            $0.weatherType = .rain
            $0.weatherFetchedAt = testBase
        }
        #expect(environment.weather.calls == 1)

        environment.now.setValue(testBase.addingTimeInterval(PetFeature.weatherRefreshInterval - 1))
        await store.send(.refresh)
        await store.receive(\.infoResponse)
        #expect(environment.weather.calls == 1)

        environment.now.setValue(testBase.addingTimeInterval(PetFeature.weatherRefreshInterval))
        await store.send(.refresh) {
            $0.isWeatherLoading = true
        }
        await store.receive(\.infoResponse)
        await waitUntil { environment.weather.calls == 2 }
        await store.skipInFlightEffects()
    }

    @Test func weatherFailureKeepsBackgroundAndNextRefreshRetries() async throws {
        let environment = try PetTestEnvironment(pet: nil)
        let store = environment.makeStore()
        await store.send(.refresh) {
            $0.isWeatherLoading = true
        }
        await store.receive(\.infoResponse)
        await waitUntil { environment.weather.calls == 1 }

        environment.weather.resume(with: .failure(URLError(.timedOut)))
        await store.receive(\.weatherResponse) {
            $0.isWeatherLoading = false
        }
        #expect(store.state.weatherType == nil)
        await store.send(.refresh) {
            $0.isWeatherLoading = true
        }
        await store.receive(\.infoResponse)
        await waitUntil { environment.weather.calls == 2 }
        await store.skipInFlightEffects()
        #expect(environment.reportedErrors.value.count == 1, "날씨 실패는 한 번 보고한다 — 오프라인 거르기는 CrashReportPolicy 몫")
        #expect(environment.reportedErrors.value.first as? URLError == URLError(.timedOut))
    }

    @Test func closeIsHandedToPresenter() async throws {
        let store = try PetTestEnvironment(pet: nil).makeStore()
        await store.send(.closeButtonTapped)
        await store.receive(\.delegate.close)
    }
}

private func makeWeather(_ type: WeatherType) -> CurrentWeather {
    CurrentWeather(cityName: "Seoul", temperature: 20, feelsLike: 19, humidity: 50,
                   weatherType: type, description: "", iconCode: "")
}

@MainActor
private final class ControlledWeatherUseCase: FetchCurrentWeatherUseCase {
    private(set) var calls = 0
    private var pending: [CheckedContinuation<CurrentWeather, Error>] = []

    func getWeather() async throws -> CurrentWeather {
        calls += 1
        return try await withCheckedThrowingContinuation { pending.append($0) }
    }

    func resume(with result: Result<CurrentWeather, Error>) {
        let waiting = pending
        pending.removeAll()
        waiting.forEach { $0.resume(with: result) }
    }
}

/// 펫 유스케이스는 실제 구현을 인메모리 저장소에 올리고, 날씨만 제어 가능한 가짜로 둔다
@MainActor
private final class PetTestEnvironment {
    let context: FailingSaveContext
    let repository: DefaultPetRepository
    let weather = ControlledWeatherUseCase()
    let reportedErrors = LockIsolated<[Error]>([])
    let now = LockIsolated(testBase)

    init(pet: Pet?) throws {
        context = makeFailingSaveContext()
        repository = DefaultPetRepository(context: context)
        if let pet { _ = try repository.createPet(pet) }
    }

    /// 화면은 저장된 펫을 그대로 보여야 한다
    func storedInfo() throws -> PetDisplayInfo? {
        try repository.readPet().map(PetDisplayInfo.init(pet:))
    }

    func makeStore() -> TestStoreOf<PetFeature> {
        let client = PetClient.live(
            fetchPetStateUseCase: DefaultFetchPetStateUseCase(petRepository: repository, now: { testBase }),
            carePetUseCase: DefaultCarePetUseCase(petRepository: repository, analytics: NoopAnalyticsTracker(), now: { testBase }),
            levelUpPetUseCase: DefaultLevelUpPetUseCase(petRepository: repository, analytics: NoopAnalyticsTracker(), now: { testBase }),
            adjustPetLevelUseCase: DefaultAdjustPetLevelUseCase(petRepository: repository, now: { testBase }),
            revivePetUseCase: DefaultRevivePetUseCase(petRepository: repository, analytics: NoopAnalyticsTracker(), now: { testBase }),
            makeFetchCurrentWeatherUseCase: { [weather] in weather },
            reportError: { [reportedErrors] error in reportedErrors.withValue { $0.append(error) } }
        )
        return TestStore(initialState: PetFeature.State()) {
            PetFeature()
        } withDependencies: {
            $0.petClient = client
            $0.date = DateGenerator { [now] in now.value }
        }
    }
}
