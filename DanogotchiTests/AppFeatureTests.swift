import ComposableArchitecture
@testable import Danogotchi
import Foundation
import Testing

/// 시작 성공 경로는 디스크 스토어·알림 센터에 묶여 있어, 준비 실패 경로와 온보딩 완료 전환만 검증한다
@MainActor
final class AppFeatureTests {
    @Test func startReportsPreparationFailureOnceAndShowsRetryAlert() async throws {
        let errors = LockIsolated<[NSError]>([])
        let failure = DatabasePreparationError(stage: .seed, underlying: CocoaError(.fileWriteOutOfSpace))
        let container = AppDIContainer(
            screenPixelSize: CGSize(width: 1179, height: 2556),
            databasePreparer: FailingDatabasePreparer(error: failure),
            reportError: { error in errors.withValue { $0.append(error as NSError) } }
        )
        let store = TestStore(initialState: AppFeature.State()) {
            AppFeature()
        } withDependencies: {
            container.installLiveClients(into: &$0)
        }
        store.exhaustivity = .off

        await store.send(.task)
        await store.receive(\.startResponse.failure)

        #expect(errors.value.count == 1, "준비 실패는 단계 정보를 붙여 한 번만 보고한다")
        let reported = try #require(errors.value.first)
        #expect(reported.domain == "danogotchi.database_preparation")
        #expect(reported.code == 4)
        #expect(store.state.phase == .failed, "앱 흐름 대신 재시도 알림을 띄운다")
        #expect(store.state.alert != nil)

        // 재시도를 누르면 다시 준비한다
        await store.send(.alert(.presented(.retryTapped)))
        await store.receive(\.startResponse.failure)
        #expect(errors.value.count == 2)
    }

    @Test func onboardingCompletionReplacesOnboardingWithMainFlow() async {
        let store = TestStore(
            initialState: AppFeature.State(phase: .onboarding(OnboardingFlowFeature.State(hasSelectedTheme: true)))
        ) {
            AppFeature()
        }
        store.exhaustivity = .off

        await store.send(.phase(.onboarding(.delegate(.completed))))
        await store.receive(\.onboardingCompleted)

        #expect(store.state.phase == .main(MainFeature.State()))
    }
}

/// 저장소를 열기 전에 실패하는 준비
struct FailingDatabasePreparer: DatabasePreparing {
    let error: Error
    func prepareIfNeeded() throws { throw error }
}
