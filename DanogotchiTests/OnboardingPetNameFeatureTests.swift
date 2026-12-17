import ComposableArchitecture
import CoreData
@testable import Danogotchi
import Testing

@MainActor
final class OnboardingPetNameFeatureTests {
    private let maxLength = 10
    private let tooLongMessage = String(localized: "이름은 \(10)자까지 지을 수 있어요")

    @Test func emptyInputShowsNoGuidanceAndLocksDone() {
        for input in ["   ", "", "\n\t "] {
            let state = makeState(name: input)
            #expect(state.errorMessage == nil, "\(input)")
            #expect(!state.isDoneEnabled, "\(input)")
        }
    }

    @Test func singleCharacterUnlocksDone() {
        let state = makeState(name: "싹")
        #expect(state.errorMessage == nil)
        #expect(state.isDoneEnabled)
    }

    @Test func tooLongNameShowsLimitAndLocksDone() {
        let tooLong = makeState(name: String(repeating: "가", count: maxLength + 1))
        #expect(tooLong.errorMessage == tooLongMessage)
        #expect(!tooLong.isDoneEnabled)

        // 상한으로 줄이면 안내가 사라지고 버튼이 열린다
        let limit = makeState(name: String(repeating: "가", count: maxLength))
        #expect(limit.errorMessage == nil)
        #expect(limit.isDoneEnabled)
    }

    @Test func doneCreatesPetWithTrimmedNameAndNotifies() async throws {
        let (store, environment) = makeStore()
        await store.send(.binding(.set(\.name, "  새싹이 "))) {
            $0.name = "  새싹이 "
        }
        await tapDoneAndFinish(store)

        let pet = try #require(try environment.pets.readPet())
        #expect(pet.name == "새싹이")
        #expect(pet.type == .sprout)
        #expect(pet.state.satiety == PetState.initialStat)
    }

    @Test func newlinesAndTabsAreTrimmedBeforeSaving() async throws {
        let (store, environment) = makeStore()
        await store.send(.binding(.set(\.name, "\t\n 새싹이 \n"))) {
            $0.name = "\t\n 새싹이 \n"
        }
        await tapDoneAndFinish(store)
        #expect(try (environment.pets.readPet()?.name) == "새싹이")
    }

    /// 공백을 지운 뒤 길이를 재므로 앞뒤 공백은 상한에 포함되지 않는다
    @Test func outerWhitespaceIsNotCountedTowardLimit() async throws {
        let (store, environment) = makeStore()
        let ten = String(repeating: "가", count: maxLength)
        await store.send(.binding(.set(\.name, "  \(ten)  "))) {
            $0.name = "  \(ten)  "
        }
        #expect(store.state.errorMessage == nil)
        #expect(store.state.isDoneEnabled)

        await tapDoneAndFinish(store)
        #expect(try (environment.pets.readPet()?.name) == ten)
    }

    @Test func innerWhitespaceIsKeptAndCounted() async throws {
        let (store, environment) = makeStore()
        // 9글자 + 공백 2개 = 11자라 상한을 넘는다
        await store.send(.binding(.set(\.name, "가 나 다라마바사아자"))) {
            $0.name = "가 나 다라마바사아자"
        }
        #expect(store.state.errorMessage == tooLongMessage)
        #expect(!store.state.isDoneEnabled)

        await store.send(.binding(.set(\.name, " 새싹 이 "))) {
            $0.name = " 새싹 이 "
        }
        await tapDoneAndFinish(store)
        #expect(try (environment.pets.readPet()?.name) == "새싹 이")
    }

    @Test func emojiAndComposedCharactersCountAsOne() {
        let emojis = String(repeating: "🐣", count: maxLength)
        #expect(makeState(name: emojis).isDoneEnabled)

        let tooMany = makeState(name: emojis + "🐣")
        #expect(tooMany.errorMessage == tooLongMessage)
        #expect(!tooMany.isDoneEnabled)

        #expect(makeState(name: "👩‍👩‍👧‍👦").isDoneEnabled)
    }

    @Test func doneWithInvalidNameDoesNothing() async throws {
        let (store, environment) = makeStore()
        await store.send(.doneButtonTapped)
        let tooLong = String(repeating: "a", count: maxLength + 1)
        await store.send(.binding(.set(\.name, tooLong))) {
            $0.name = tooLong
        }
        await store.send(.doneButtonTapped)
        #expect(!store.state.isSaving)
        #expect(try (environment.pets.readPet()) == nil)
    }

    @Test func saveFailureAlertsAndSameInputCanRetry() async throws {
        let (store, environment) = makeStore()
        await store.send(.binding(.set(\.name, "새싹이"))) {
            $0.name = "새싹이"
        }
        environment.context.failsSave = true
        await store.send(.doneButtonTapped) {
            $0.isSaving = true
        }
        await store.receive(\.createResponse) {
            $0.isSaving = false
            $0.alert = .notice(TextState("잠시 후 다시 시도해주세요"))
        }
        #expect(try (environment.pets.readPet()) == nil)

        environment.context.failsSave = false
        await store.send(.alert(.dismiss)) {
            $0.alert = nil
        }
        await tapDoneAndFinish(store)
        #expect(try (environment.pets.readPet()?.name) == "새싹이")
    }

    private func makeState(name: String) -> OnboardingPetNameFeature.State {
        OnboardingPetNameFeature.State(petType: .sprout, name: name)
    }

    private func tapDoneAndFinish(_ store: TestStoreOf<OnboardingPetNameFeature>) async {
        await store.send(.doneButtonTapped) {
            $0.isSaving = true
        }
        await store.receive(\.createResponse) {
            $0.isSaving = false
        }
        await store.receive(\.delegate.finished)
    }

    private func makeStore() -> (TestStoreOf<OnboardingPetNameFeature>, OnboardingTestEnvironment) {
        let environment = OnboardingTestEnvironment()
        let store = TestStore(initialState: OnboardingPetNameFeature.State(petType: .sprout)) {
            OnboardingPetNameFeature()
        } withDependencies: {
            $0.onboardingClient = environment.client
        }
        return (store, environment)
    }
}
