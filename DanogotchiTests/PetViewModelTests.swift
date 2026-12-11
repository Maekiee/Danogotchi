import CoreData
@testable import Danogotchi
import Foundation
import RxCocoa
import RxSwift
import Testing

@MainActor
final class PetViewModelTests {
    @Test func appearLoadsSettledPetInfoWithoutToast() throws {
        let screen = try PetTestScreen(pet: makePet(satiety: 50))
        screen.appear.accept(())
        #expect(screen.infos.count == 1)
        #expect(screen.infos.last?.pet.name == "테스트")
        #expect(abs((screen.infos.last?.pet.state.satiety ?? 0) - 50) <= 0.01)
        #expect(screen.infos.last?.mood == .hungry)
        #expect(screen.toasts.isEmpty)
    }

    @Test func missingPetEmitsNothing() throws {
        let screen = try PetTestScreen(pet: nil)
        screen.appear.accept(())
        screen.care.accept(.satiety)
        screen.levelUp.accept(())
        screen.levelDelta.accept(1)
        screen.revive.accept(())
        #expect(screen.infos.isEmpty)
        #expect(screen.toasts.isEmpty)
    }

    @Test func loadFailureShowsToastAndKeepsPreviousInfo() throws {
        let screen = try PetTestScreen(pet: makePet())
        screen.appear.accept(())
        // 조회가 곧 정산 저장이므로 저장 실패가 조회 실패다
        screen.context.failsSave = true
        screen.becomeActive.accept(())
        #expect(screen.infos.count == 1)
        #expect(screen.toasts == [String(localized: "상태를 불러오지 못했어요. 다시 시도해주세요.")])
        #expect(screen.reporter.errors.isEmpty, "정산 저장 실패는 saveOrRollback이 이미 기록한다 — 화면에서 다시 보고하지 않는다")
    }

    @Test func careRecoversStatAndPersistsWithoutToast() throws {
        let screen = try PetTestScreen(pet: makePet(satiety: 50))
        screen.care.accept(.satiety)
        #expect(abs((screen.infos.last?.pet.state.satiety ?? 0) - 75) <= 0.01)
        #expect(screen.toasts.isEmpty)
        #expect(try abs((screen.repository.readPet()?.state.satiety ?? 0) - 75) <= 0.01)
    }

    /// 거절돼도 화면은 다시 그리고 이유를 알린다
    @Test func careOnFullStatRedrawsAndExplains() throws {
        let screen = try PetTestScreen(pet: makePet(satiety: 100))
        screen.care.accept(.satiety)
        #expect(screen.infos.count == 1)
        #expect(screen.toasts == [String(localized: "이미 충분해요")])
    }

    @Test func careOnDeadPetRedrawsAndAsksToRevive() throws {
        let screen = try PetTestScreen(pet: makePet(satiety: 50, hp: 0))
        screen.care.accept(.satiety)
        #expect(abs((screen.infos.last?.pet.state.satiety ?? 0) - 50) <= 0.01)
        #expect(screen.toasts == [String(localized: "먼저 부활시켜 주세요")])
    }

    @Test func levelUpWithoutExperienceRedrawsAndExplains() throws {
        let screen = try PetTestScreen(pet: makePet(level: 2, experience: 0))
        screen.levelUp.accept(())
        #expect(screen.infos.last?.pet.level == 2)
        #expect(screen.toasts == [String(localized: "경험치가 부족해요")])
    }

    @Test func reviveOnAlivePetRedrawsAndExplains() throws {
        let screen = try PetTestScreen(pet: makePet())
        screen.revive.accept(())
        #expect(screen.infos.count == 1)
        #expect(screen.toasts == [String(localized: "아직 건강해요")])
    }

    @Test func levelUpAppliesWhenExperienceIsEnough() throws {
        let screen = try PetTestScreen(pet: makePet(level: 0, experience: 1000))
        screen.levelUp.accept(())
        #expect(screen.infos.last?.pet.level == 1)
        #expect(screen.infos.last?.pet.experience == 0)
        #expect(screen.toasts.isEmpty)
    }

    @Test func reviveRestoresDeadPet() throws {
        let screen = try PetTestScreen(pet: makePet(satiety: 0, hydration: 0, fun: 0, cleanliness: 0, hp: 0))
        screen.revive.accept(())
        #expect(abs((screen.infos.last?.pet.state.hp ?? 0) - PetState.maxHP) <= 0.01)
        #expect(abs((screen.infos.last?.pet.state.satiety ?? 0) - PetState.reviveFloor) <= 0.01)
        #expect(screen.toasts.isEmpty)
    }

    @Test func levelDeltaMovesLevelWithinBounds() throws {
        let screen = try PetTestScreen(pet: makePet(level: 0))
        screen.levelDelta.accept(-1)
        #expect(screen.infos.last?.pet.level == 0)
        screen.levelDelta.accept(1)
        #expect(screen.infos.last?.pet.level == 1)
        screen.levelDelta.accept(Pet.maxLevel + 5)
        #expect(screen.infos.last?.pet.level == Pet.maxLevel)
        #expect(screen.toasts.isEmpty)
    }

    @Test func saveFailureShowsToastAndLeavesStoredPetUntouched() throws {
        let screen = try PetTestScreen(pet: makePet(satiety: 50))
        screen.context.failsSave = true
        screen.care.accept(.satiety)
        #expect(screen.infos.isEmpty)
        #expect(screen.toasts == [String(localized: "저장하지 못했어요. 다시 시도해주세요.")])
        #expect(try abs((screen.repository.readPet()?.state.satiety ?? 0) - 50) <= 0.01)
    }

    @Test func weatherLoadsOncePerRefreshAndIgnoresReentryWhileLoading() async throws {
        let screen = try PetTestScreen(pet: nil)
        let requested = TestExpectation(description: "weather requested")
        screen.weather.onCall = { requested.fulfill() }
        screen.appear.accept(())
        // 응답 전 재진입은 새 요청을 만들지 않는다
        screen.becomeActive.accept(())
        await fulfillment(of: [requested], timeout: 2)
        #expect(screen.weather.calls == 1)

        let delivered = TestExpectation(description: "weather delivered")
        screen.onWeather = { _ in delivered.fulfill() }
        screen.weather.resume(with: .success(makeWeather(.rain)))
        await fulfillment(of: [delivered], timeout: 2)
        #expect(screen.weathers == [.rain])

        let again = TestExpectation(description: "second request after completion")
        screen.weather.onCall = { again.fulfill() }
        screen.becomeActive.accept(())
        await fulfillment(of: [again], timeout: 2)
        #expect(screen.weather.calls == 2)
    }

    @Test func weatherFailureEmitsNothingAndNextRefreshRetries() async throws {
        let screen = try PetTestScreen(pet: nil)
        let requested = TestExpectation(description: "weather requested")
        screen.weather.onCall = { requested.fulfill() }
        screen.appear.accept(())
        await fulfillment(of: [requested], timeout: 2)

        screen.weather.onCall = nil
        screen.weather.resume(with: .failure(URLError(.timedOut)))
        // 실패 처리가 끝나면 다음 진입에서 다시 요청한다
        let retried = await eventually {
            screen.becomeActive.accept(())
            return screen.weather.calls == 2
        }
        #expect(retried)
        #expect(screen.weathers.isEmpty)
        #expect(screen.reporter.errors.count == 1, "날씨 실패는 한 번 보고한다 — 오프라인 거르기는 CrashReportPolicy 몫")
        #expect(screen.reporter.errors.first as? URLError == URLError(.timedOut))
    }

    private func eventually(_ condition: @MainActor () -> Bool, timeout: TimeInterval = 2) async -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if condition() { return true }
            await Task.yield()
        }
        return condition()
    }
}

private func makeWeather(_ type: WeatherType) -> CurrentWeather {
    CurrentWeather(cityName: "Seoul", temperature: 20, feelsLike: 19, humidity: 50,
                   weatherType: type, description: "", iconCode: "")
}

@MainActor
private final class ControlledWeatherUseCase: FetchCurrentWeatherUseCase {
    private(set) var calls = 0
    var onCall: (() -> Void)?
    private var pending: [CheckedContinuation<CurrentWeather, Error>] = []

    func getWeather() async throws -> CurrentWeather {
        calls += 1
        onCall?()
        return try await withCheckedThrowingContinuation { pending.append($0) }
    }

    func resume(with result: Result<CurrentWeather, Error>) {
        let waiting = pending
        pending.removeAll()
        waiting.forEach { $0.resume(with: result) }
    }
}

private final class ErrorRecorder {
    private(set) var errors: [Error] = []
    func record(_ error: Error) { errors.append(error) }
}

/// 펫 유스케이스는 실제 구현을 인메모리 저장소에 올리고, 날씨만 제어 가능한 가짜로 둔다
@MainActor
private final class PetTestScreen {
    let context: FailingSaveContext
    let repository: DefaultPetRepository
    let weather = ControlledWeatherUseCase()
    let reporter = ErrorRecorder()
    let appear = PublishRelay<Void>()
    let becomeActive = PublishRelay<Void>()
    let care = PublishRelay<PetCareStat>()
    let levelUp = PublishRelay<Void>()
    let levelDelta = PublishRelay<Int>()
    let revive = PublishRelay<Void>()
    private(set) var infos: [PetDisplayInfo] = []
    private(set) var toasts: [String] = []
    private(set) var weathers: [WeatherType] = []
    var onWeather: ((WeatherType) -> Void)?
    private let viewModel: PetViewModel
    private let bag = DisposeBag()

    init(pet: Pet?) throws {
        context = makeFailingSaveContext()
        repository = DefaultPetRepository(context: context)
        if let pet { _ = try repository.createPet(pet) }
        viewModel = PetViewModel(
            fetchPetStateUseCase: DefaultFetchPetStateUseCase(petRepository: repository, now: { testBase }),
            carePetUseCase: DefaultCarePetUseCase(petRepository: repository, analytics: NoopAnalyticsTracker(), now: { testBase }),
            levelUpPetUseCase: DefaultLevelUpPetUseCase(petRepository: repository, analytics: NoopAnalyticsTracker(), now: { testBase }),
            adjustPetLevelUseCase: DefaultAdjustPetLevelUseCase(petRepository: repository, now: { testBase }),
            revivePetUseCase: DefaultRevivePetUseCase(petRepository: repository, analytics: NoopAnalyticsTracker(), now: { testBase }),
            fetchCurrentWeatherUseCase: weather,
            reportError: { [reporter] in reporter.record($0) }
        )
        let output = viewModel.transform(input: .init(
            viewWillAppear: appear.asObservable(),
            didBecomeActive: becomeActive.asObservable(),
            careTapped: care.asObservable(),
            levelUpTapped: levelUp.asObservable(),
            levelDeltaTapped: levelDelta.asObservable(),
            reviveTapped: revive.asObservable()
        ))
        output.info.drive(onNext: { [weak self] in self?.infos.append($0) }).disposed(by: bag)
        output.toastMessage.emit(onNext: { [weak self] in self?.toasts.append($0) }).disposed(by: bag)
        output.weatherType.drive(onNext: { [weak self] type in
            self?.weathers.append(type)
            self?.onWeather?(type)
        }).disposed(by: bag)
    }
}
