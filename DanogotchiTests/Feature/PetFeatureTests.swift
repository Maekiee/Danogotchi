import ComposableArchitecture
@testable import DesignSystem
@testable import Domain
@testable import FeatureMain
import Foundation
import Testing

@MainActor
final class PetFeatureTests {
    private let status = PetStatus(pet: makePet(satiety: 50))

    // MARK: - 조회

    @Test func refreshLoadsPetWithoutToast() async {
        let store = makeStore { $0.fetchInfo = { [status] in status } }
        await store.send(.refresh)
        await store.receive(\.infoResponse.success) {
            $0.info = self.status
        }
        await store.finish()
    }

    @Test func missingPetShowsNothing() async {
        let store = makeStore {
            $0.fetchInfo = { nil }
            $0.care = { _ in nil }
            $0.levelUp = { nil }
            $0.adjustLevel = { _ in nil }
        }
        await store.send(.refresh)
        await store.receive(\.infoResponse.success)
        for action: PetFeature.Action in [.careButtonTapped(.satiety), .levelUpButtonTapped, .levelDeltaButtonTapped(1)] {
            await store.send(action)
            await store.receive(\.actionResponse.success)
        }
        await store.finish()
    }

    @Test func loadFailureShowsToastAndKeepsPreviousInfo() async {
        let reportCount = LockIsolated(0)
        let store = makeStore(state: PetFeature.State(info: status, weatherFetchedAt: testBase)) {
            $0.fetchInfo = { throw CocoaError(.fileReadUnknown) }
            $0.reportError = { _ in reportCount.withValue { $0 += 1 } }
        }
        await store.send(.refresh)
        await store.receive(\.infoResponse.failure) {
            $0.toast = String(localized: "상태를 불러오지 못했어요. 다시 시도해주세요.")
        }
        #expect(store.state.info == status)
        #expect(reportCount.value == 1)

        await store.send(.toastDismissed) {
            $0.toast = nil
        }
        await store.finish()
    }

    @Test func deadPetShowsFarewellInsteadOfMood() {
        #expect(PetFeature.State().moodTitle == nil)
        #expect(PetFeature.State(info: status).moodTitle == PetMood.hungry.title)
        #expect(PetFeature.State(info: PetStatus(pet: makePet(hp: 0))).moodTitle == String(localized: "세상을 떠났어요"))
    }

    // MARK: - 조작

    @Test func actionsRedrawWithResultWithoutToast() async {
        let calls = LockIsolated<[String]>([])
        let result = PetActionResult(info: status, rejection: nil)
        let store = makeStore {
            $0.care = { stat in
                calls.withValue { $0.append("care \(stat)") }
                return result
            }
            $0.levelUp = {
                calls.withValue { $0.append("levelUp") }
                return result
            }
            $0.adjustLevel = { delta in
                calls.withValue { $0.append("adjustLevel \(delta)") }
                return result
            }
        }
        await store.send(.careButtonTapped(.fun))
        await store.receive(\.actionResponse.success) {
            $0.info = self.status
        }
        await store.send(.levelUpButtonTapped)
        await store.receive(\.actionResponse.success)
        await store.send(.levelDeltaButtonTapped(-1))
        await store.receive(\.actionResponse.success)
        #expect(calls.value == ["care \(PetCareStat.fun)", "levelUp", "adjustLevel -1"])
        await store.finish()
    }

    /// 거절돼도 화면은 다시 그리고 이유를 알린다
    @Test func rejectedActionsRedrawAndExplain() async {
        let messages: [(PetActionRejection, String)] = [
            (.alreadyFull, String(localized: "이미 충분해요")),
            (.dead, String(localized: "먼저 부활시켜 주세요")),
            (.notEnoughExperience, String(localized: "경험치가 부족해요")),
            (.alive, String(localized: "아직 건강해요"))
        ]
        for (rejection, message) in messages {
            let store = makeStore { $0.levelUp = { [status] in PetActionResult(info: status, rejection: rejection) } }
            await store.send(.levelUpButtonTapped)
            await store.receive(\.actionResponse.success) {
                $0.info = self.status
                $0.toast = message
            }
            await store.finish()
        }
    }

    /// 부활은 확인 알림을 거친다
    @Test func reviveAsksFirstAndRunsWhenConfirmed() async {
        let revived = PetStatus(pet: makePet())
        let store = makeStore()
        await store.send(.reviveButtonTapped) {
            $0.alert = .revive
        }
        await store.send(.alert(.dismiss)) {
            $0.alert = nil
        }

        store.dependencies.petClient.revive = { PetActionResult(info: revived, rejection: nil) }
        await store.send(.reviveButtonTapped) {
            $0.alert = .revive
        }
        await store.send(.alert(.presented(.confirmButtonTapped))) {
            $0.alert = nil
        }
        await store.receive(\.actionResponse.success) {
            $0.info = revived
        }
        await store.finish()
    }

    @Test func saveFailureShowsToastAndKeepsInfo() async {
        let reportCount = LockIsolated(0)
        let store = makeStore(state: PetFeature.State(info: status)) {
            $0.care = { _ in throw CocoaError(.fileWriteOutOfSpace) }
            $0.reportError = { _ in reportCount.withValue { $0 += 1 } }
        }
        await store.send(.careButtonTapped(.satiety))
        await store.receive(\.actionResponse.failure) {
            $0.toast = String(localized: "저장하지 못했어요. 다시 시도해주세요.")
        }
        #expect(store.state.info == status)
        #expect(reportCount.value == 1)
        await store.finish()
    }

    // MARK: - 날씨

    @Test func weatherLoadsOncePerIntervalAndIgnoresReentryWhileLoading() async {
        let now = LockIsolated(testBase)
        let (weather, continuation) = AsyncStream.makeStream(of: WeatherType.self)
        let store = makeStore(state: PetFeature.State()) {
            $0.fetchInfo = { nil }
            $0.fetchWeather = {
                for await type in weather { return type }
                throw CancellationError()
            }
        }
        store.dependencies.date = DateGenerator { now.value }

        await store.send(.refresh) {
            $0.weatherStatus = .loading
        }
        await store.receive(\.infoResponse)
        await store.send(.refresh)
        await store.receive(\.infoResponse)
        continuation.yield(.rain)
        await store.receive(\.weatherResponse.success) {
            $0.weatherStatus = .idle
            $0.weatherType = .rain
            $0.weatherFetchedAt = testBase
        }

        now.setValue(testBase.addingTimeInterval(PetFeature.weatherRefreshInterval - 1))
        await store.send(.refresh)
        await store.receive(\.infoResponse)

        now.setValue(testBase.addingTimeInterval(PetFeature.weatherRefreshInterval))
        await store.send(.refresh) {
            $0.weatherStatus = .loading
        }
        await store.receive(\.infoResponse)
        continuation.yield(.clear)
        await store.receive(\.weatherResponse.success) {
            $0.weatherStatus = .idle
            $0.weatherType = .clear
            $0.weatherFetchedAt = now.value
        }
        await store.finish()
    }

    @Test func weatherFailureKeepsBackgroundAndNextRefreshRetries() async {
        let reported = LockIsolated<[any Error]>([])
        let (failures, continuation) = AsyncStream.makeStream(of: URLError.self)
        let store = makeStore(state: PetFeature.State(weatherType: .rain)) {
            $0.fetchInfo = { nil }
            $0.fetchWeather = {
                for await error in failures { throw error }
                throw CancellationError()
            }
            $0.reportError = { error in reported.withValue { $0.append(error) } }
        }
        for count in 1...2 {
            await store.send(.refresh) {
                $0.weatherStatus = .loading
            }
            await store.receive(\.infoResponse)
            continuation.yield(URLError(.timedOut))
            await store.receive(\.weatherResponse.failure) {
                $0.weatherStatus = .idle
            }
            #expect(reported.value.count == count, "날씨 실패는 한 번 보고한다 — 오프라인 거르기는 CrashReportPolicy 몫")
        }
        #expect(reported.value.first as? URLError == URLError(.timedOut))
        await store.finish()
    }

    @Test func closeIsHandedToPresenter() async {
        let store = makeStore()
        await store.send(.closeButtonTapped)
        await store.receive(\.delegate.close)
        await store.finish()
    }

    /// 기본 State는 날씨를 방금 읽은 상태
    private func makeStore(
        state: PetFeature.State = PetFeature.State(weatherFetchedAt: testBase),
        _ update: (inout PetClient) -> Void = { _ in }
    ) -> TestStoreOf<PetFeature> {
        TestStore(initialState: state) {
            PetFeature()
        } withDependencies: {
            $0.date = .constant(testBase)
            update(&$0.petClient)
        }
    }
}
