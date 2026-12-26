import ComposableArchitecture
@testable import Domain
@testable import FeatureSetup
import Foundation
import Testing

@MainActor
final class OnboardingFlowFeatureTests {
    @Test func startsAtInterestOrEggSelectionByThemeProgress() {
        #expect(OnboardingFlowFeature.State(hasSelectedTheme: false).root == .interest(OnboardingInterestFeature.State()))
        #expect(OnboardingFlowFeature.State(hasSelectedTheme: true).root == .eggSelection(EggSelectionFeature.State()))
    }

    @Test func finishedInterestPushesThemeSearch() async {
        let store = makeStore()
        await store.send(.root(.interest(.delegate(.finished)))) {
            $0.path.append(.searchTheme(SearchThemeFeature.State(mode: .onboarding)))
        }
        await store.finish()
    }

    @Test func savedThemeWithoutPetPushesEggSelection() async throws {
        let store = makeStore { $0.onboardingClient.fetchProgress = { .needsPet } }
        let themeID = try await pushThemeSearch(store)
        await store.send(.path(.element(id: themeID, action: .searchTheme(.delegate(.themeSaved)))))
        await store.receive(\.progressResponse.success) {
            $0.path[id: 1] = .eggSelection(EggSelectionFeature.State())
        }
        await store.finish()
    }

    @Test func savedThemeWithPetCompletesOnboarding() async throws {
        let store = makeStore { $0.onboardingClient.fetchProgress = { .completed } }
        let themeID = try await pushThemeSearch(store)
        await store.send(.path(.element(id: themeID, action: .searchTheme(.delegate(.themeSaved)))))
        await store.receive(\.progressResponse.success)
        await store.receive(\.delegate.completed)
        #expect(store.state.path.count == 1)
        await store.finish()
    }

    @Test func progressFailureAlertsAndRetryChecksAgain() async throws {
        let fails = LockIsolated(true)
        let reportCount = LockIsolated(0)
        let store = makeStore {
            $0.onboardingClient.fetchProgress = {
                if fails.value { throw CocoaError(.fileReadUnknown) }
                return .needsPet
            }
            $0.onboardingClient.reportError = { _ in reportCount.withValue { $0 += 1 } }
            $0.continuousClock = ImmediateClock()
        }
        let themeID = try await pushThemeSearch(store)
        await store.send(.path(.element(id: themeID, action: .searchTheme(.delegate(.themeSaved)))))
        await store.receive(\.progressResponse.failure) {
            $0.alert = AlertState {
                TextState("데이터 조회 실패")
            } actions: {
                ButtonState(action: .retryButtonTapped) { TextState("재시도") }
            } message: {
                TextState("데이터를 불러오지 못했어요. 다시 시도해주세요.")
            }
        }
        #expect(reportCount.value == 1)
        #expect(store.state.path.count == 1)

        fails.setValue(false)
        await store.send(.alert(.presented(.retryButtonTapped))) {
            $0.alert = nil
        }
        await store.receive(\.progressResponse.success) {
            $0.path[id: 1] = .eggSelection(EggSelectionFeature.State())
        }
        await store.finish()
    }

    @Test func myPhotoOpensCoverAndCloseReturnsToThemeSearch() async throws {
        let store = makeStore()
        let themeID = try await pushThemeSearch(store)
        await store.send(.path(.element(id: themeID, action: .searchTheme(.delegate(.myPhotoTapped))))) {
            $0.photoTheme = PhotoThemeFeature.State(showsCloseButton: true)
        }

        await store.send(.photoTheme(.presented(.delegate(.close)))) {
            $0.photoTheme = nil
        }
        await store.send(.photoThemeDismissed)
        #expect(store.state.path.count == 1)
        await store.finish()
    }

    @Test func savedPhotoThemeContinuesAfterCoverIsDismissed() async throws {
        let store = makeStore { $0.onboardingClient.fetchProgress = { .needsPet } }
        let themeID = try await pushThemeSearch(store)
        await store.send(.path(.element(id: themeID, action: .searchTheme(.delegate(.myPhotoTapped))))) {
            $0.photoTheme = PhotoThemeFeature.State(showsCloseButton: true)
        }
        await store.send(.photoTheme(.presented(.delegate(.themeSaved)))) {
            $0.photoTheme = nil
            $0.isPhotoThemeSaved = true
        }
        #expect(store.state.path.count == 1, "화면이 닫히기 전에는 넘어가지 않는다")

        await store.send(.photoThemeDismissed) {
            $0.isPhotoThemeSaved = false
        }
        await store.receive(\.progressResponse.success) {
            $0.path[id: 1] = .eggSelection(EggSelectionFeature.State())
        }
        await store.finish()
    }

    @Test func selectedEggPushesPetNameAndFinishedNameCompletes() async throws {
        let store = makeStore(hasSelectedTheme: true)
        await store.send(.root(.eggSelection(.delegate(.selected(.sprout))))) {
            $0.path.append(.petName(OnboardingPetNameFeature.State(petType: .sprout)))
        }

        let nameID = try #require(store.state.path.ids.last)
        await store.send(.path(.element(id: nameID, action: .petName(.delegate(.finished)))))
        await store.receive(\.delegate.completed)
        await store.finish()
    }

    @Test func eggSelectedAfterThemeSearchPushesPetName() async throws {
        let store = makeStore { $0.onboardingClient.fetchProgress = { .needsPet } }
        let themeID = try await pushThemeSearch(store)
        await store.send(.path(.element(id: themeID, action: .searchTheme(.delegate(.themeSaved)))))
        await store.receive(\.progressResponse.success) {
            $0.path[id: 1] = .eggSelection(EggSelectionFeature.State())
        }
        let eggID = try #require(store.state.path.ids.last)

        await store.send(.path(.element(id: eggID, action: .eggSelection(.delegate(.selected(.sprout)))))) {
            $0.path.append(.petName(OnboardingPetNameFeature.State(petType: .sprout)))
        }
        await store.finish()
    }

    @Test func leavingThemeSearchCancelsItsPendingRequest() async throws {
        let isCancelled = LockIsolated(false)
        let store = makeStore {
            $0.searchThemeClient.search = { _, _ in
                try await withTaskCancellationHandler {
                    try await Task.never()
                } onCancel: {
                    isCancelled.setValue(true)
                }
            }
        }
        let themeID = try await pushThemeSearch(store)
        await store.send(.path(.element(id: themeID, action: .searchTheme(.appeared)))) {
            $0.path[id: themeID, case: \.searchTheme]?.loadStatus = .loading
            $0.path[id: themeID, case: \.searchTheme]?.query = "library"
        }
        #expect(!isCancelled.value)

        await store.send(.path(.popFrom(id: themeID))) {
            $0.path.pop(from: themeID)
        }
        await waitUntil { isCancelled.value }
        #expect(store.state.path.isEmpty)
        await store.finish()
    }

    private func pushThemeSearch(_ store: TestStoreOf<OnboardingFlowFeature>) async throws -> StackElementID {
        await store.send(.root(.interest(.delegate(.finished)))) {
            $0.path.append(.searchTheme(SearchThemeFeature.State(mode: .onboarding)))
        }
        return try #require(store.state.path.ids.last)
    }

    private func makeStore(
        hasSelectedTheme: Bool = false, dependencies: (inout DependencyValues) -> Void = { _ in }
    ) -> TestStoreOf<OnboardingFlowFeature> {
        TestStore(initialState: OnboardingFlowFeature.State(hasSelectedTheme: hasSelectedTheme)) {
            OnboardingFlowFeature()
        } withDependencies: {
            dependencies(&$0)
        }
    }
}
