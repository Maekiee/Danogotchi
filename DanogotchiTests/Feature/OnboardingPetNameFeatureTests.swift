import ComposableArchitecture
@testable import Domain
@testable import FeatureSetup
@testable import FeatureSupport
import Foundation
import Testing

@MainActor
final class OnboardingPetNameFeatureTests {
    @Test func emptyInputShowsNoGuidanceAndLocksDone() {
        for input in ["   ", "", "\n\t "] {
            let state = makeState(name: input)
            #expect(state.errorMessage == nil, "\(input)")
            #expect(!state.isDoneEnabled, "\(input)")
        }
    }

    @Test func tooLongNameShowsLimitAndLocksDone() {
        let tooLong = makeState(name: String(repeating: "가", count: Pet.maxNameLength + 1))
        #expect(tooLong.errorMessage == String(localized: "이름은 \(Pet.maxNameLength)자까지 지을 수 있어요"))
        #expect(!tooLong.isDoneEnabled)

        let limit = makeState(name: String(repeating: "가", count: Pet.maxNameLength))
        #expect(limit.errorMessage == nil)
        #expect(limit.isDoneEnabled)
    }

    @Test func doneCreatesPetWithTrimmedNameAndNotifies() async {
        let created = LockIsolated<[String]>([])
        let store = makeStore {
            $0.createPet = { type, name in created.withValue { $0.append("\(type) \(name)") } }
        }
        await store.send(.binding(.set(\.name, "\t\n 새싹 이 \n"))) {
            $0.name = "\t\n 새싹 이 \n"
        }
        await tapDoneAndFinish(store)
        #expect(created.value == ["\(PetType.sprout) 새싹 이"])
        await store.finish()
    }

    @Test func doneWithInvalidNameDoesNothing() async {
        let store = makeStore()
        await store.send(.doneButtonTapped)

        let tooLong = String(repeating: "a", count: Pet.maxNameLength + 1)
        await store.send(.binding(.set(\.name, tooLong))) {
            $0.name = tooLong
        }
        await store.send(.doneButtonTapped)
        await store.finish()
    }

    @Test func doneWhileSavingIsIgnored() async {
        let store = makeStore(state: OnboardingPetNameFeature.State(petType: .sprout, name: "새싹이", saveStatus: .saving))
        await store.send(.doneButtonTapped)
        await store.finish()
    }

    @Test func saveFailureAlertsAndSameInputCanRetry() async {
        let fails = LockIsolated(true)
        let reportCount = LockIsolated(0)
        let store = makeStore(state: makeState(name: "새싹이")) {
            $0.createPet = { _, _ in if fails.value { throw CocoaError(.fileWriteOutOfSpace) } }
            $0.reportError = { _ in reportCount.withValue { $0 += 1 } }
        }

        await store.send(.doneButtonTapped) {
            $0.saveStatus = .saving
        }
        await store.receive(\.createResponse) {
            $0.saveStatus = .idle
            $0.alert = .notice(TextState("잠시 후 다시 시도해주세요"))
        }
        #expect(reportCount.value == 1)

        fails.setValue(false)
        await store.send(.alert(.dismiss)) {
            $0.alert = nil
        }
        await tapDoneAndFinish(store)
        await store.finish()
    }

    private func makeState(name: String) -> OnboardingPetNameFeature.State {
        OnboardingPetNameFeature.State(petType: .sprout, name: name)
    }

    private func tapDoneAndFinish(_ store: TestStoreOf<OnboardingPetNameFeature>) async {
        await store.send(.doneButtonTapped) {
            $0.saveStatus = .saving
        }
        await store.receive(\.createResponse) {
            $0.saveStatus = .idle
        }
        await store.receive(\.delegate.finished)
    }

    private func makeStore(
        state: OnboardingPetNameFeature.State = OnboardingPetNameFeature.State(petType: .sprout),
        _ update: (inout OnboardingClient) -> Void = { _ in }
    ) -> TestStoreOf<OnboardingPetNameFeature> {
        TestStore(initialState: state) {
            OnboardingPetNameFeature()
        } withDependencies: {
            update(&$0.onboardingClient)
        }
    }
}
