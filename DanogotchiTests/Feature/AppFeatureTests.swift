import ComposableArchitecture
@testable import Domain
@testable import FeatureMain
@testable import FeatureSetup
import Foundation
import Testing

@MainActor
final class AppFeatureTests {
    private let startFailed = AlertState<AppFeature.Action.Alert> {
        TextState("데이터 준비 실패")
    } actions: {
        ButtonState(action: .retryButtonTapped) { TextState("재시도") }
    } message: {
        TextState("데이터를 준비하지 못했어요. 다시 시도해주세요.")
    }

    @Test func startReportsPreparationFailureOnceAndShowsRetryAlert() async {
        let reportCount = LockIsolated(0)
        let store = makeStore {
            $0.prepareDatabase = { throw CocoaError(.fileWriteOutOfSpace) }
            $0.reportError = { _ in reportCount.withValue { $0 += 1 } }
        }

        await store.send(.appeared)
        await store.receive(\.startResponse.failure) {
            $0.phase = .failed
            $0.alert = self.startFailed
        }
        #expect(reportCount.value == 1)

        await store.send(.alert(.presented(.retryButtonTapped))) {
            $0.phase = .preparing
            $0.alert = nil
        }
        await store.receive(\.startResponse.failure) {
            $0.phase = .failed
            $0.alert = self.startFailed
        }
        #expect(reportCount.value == 2)
        await store.finish()
    }

    @Test(arguments: [
        (OnboardingProgress.needsTheme, AppFeature.Phase.State.onboarding(.init(hasSelectedTheme: false))),
        (.needsPet, .onboarding(.init(hasSelectedTheme: true))),
        (.completed, .main(.init()))
    ])
    func startContinuesFromOnboardingProgress(progress: OnboardingProgress, phase: AppFeature.Phase.State) async {
        let store = makeStore {
            $0.prepareDatabase = {}
            $0.fetchOnboardingProgress = { progress }
            $0.recordStoreContext = {}
            $0.refreshReminder = {}
        }

        await store.send(.appeared)
        await store.receive(\.startResponse.success) { $0.phase = phase }
        await store.finish()
    }

    /// 뒷정리가 실패해도 앱은 시작하고 실패마다 한 번씩 보고한다
    @Test func finishingFailuresAreReportedWithoutBlockingStart() async {
        let reported = LockIsolated<[Int]>([])
        let store = makeStore {
            $0.prepareDatabase = {}
            $0.fetchOnboardingProgress = { .completed }
            $0.recordStoreContext = { throw CocoaError(.fileReadUnknown) }
            $0.refreshReminder = { throw CocoaError(.fileReadCorruptFile) }
            $0.reportError = { error in reported.withValue { $0.append((error as NSError).code) } }
        }

        await store.send(.appeared)
        await store.receive(\.startResponse.success) { $0.phase = .main(MainFeature.State()) }
        await store.finish()
        #expect(reported.value == [CocoaError.fileReadUnknown.rawValue, CocoaError.fileReadCorruptFile.rawValue])
    }

    @Test func onboardingCompletionReplacesOnboardingWithMainFlow() async {
        let store = TestStore(
            initialState: AppFeature.State(phase: .onboarding(OnboardingFlowFeature.State(hasSelectedTheme: true)))
        ) {
            AppFeature()
        }

        await store.send(.phase(.onboarding(.delegate(.completed))))
        await store.receive(\.onboardingCompleted) {
            $0.phase = .main(MainFeature.State())
        }
        await store.finish()
    }

    private func makeStore(_ update: (inout AppClient) -> Void) -> TestStoreOf<AppFeature> {
        TestStore(initialState: AppFeature.State()) {
            AppFeature()
        } withDependencies: {
            update(&$0.appClient)
            $0.continuousClock = ImmediateClock()
        }
    }
}
