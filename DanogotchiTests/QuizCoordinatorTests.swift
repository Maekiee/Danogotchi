@testable import Danogotchi
import Foundation
import Testing
import UIKit

@MainActor
final class QuizCoordinatorTests {
    private final class SpyDelegate: QuizCoordinatorDelegate {
        private(set) var finished = 0
        func quizCoordinatorDidFinish() { finished += 1 }
    }

    /// present·alert는 키 윈도우가 있어야 presentedViewController에 잡힌다
    private struct Fixture {
        let coordinator: QuizCoordinator
        let navigation: UINavigationController
        let delegate: SpyDelegate
        let window: UIWindow
        let words: [Vocab]
    }

    private func makeFixture() -> Fixture {
        let words = makeQuizWords(4)
        let navigation = UINavigationController()
        let delegate = SpyDelegate()
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        let container = AppDIContainer(screenPixelSize: CGSize(width: 1179, height: 2556), window: window)
            .makeMainDIContainer().makeQuizDIContainer()
        let coordinator = QuizCoordinator(container: container, navigationController: navigation,
                                          quizData: QuizData(words: words, allWord: words))
        coordinator.delegate = delegate
        window.rootViewController = navigation
        window.makeKeyAndVisible()
        coordinator.start()
        return Fixture(coordinator: coordinator, navigation: navigation, delegate: delegate, window: window, words: words)
    }

    private func makeResult(_: Fixture, incorrect: [Vocab]) -> QuizResult {
        QuizResult(correct: 4 - incorrect.count, total: 4, incorrectWords: incorrect,
                   experience: ExperienceGain(earned: 20 * (4 - incorrect.count), perfectBonus: 0))
    }

    /// 메인 액터를 비워 두고 기다린다 — Swift Testing에서는 RunLoop을 직접 돌려도 main queue 작업이 실행되지 않는다
    private func waitUntil(_ condition: () -> Bool, timeout: TimeInterval = 3) async -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if condition() { return true }
            try? await Task.sleep(nanoseconds: 50_000_000)
        }
        return condition()
    }

    @Test func startShowsQuizScreenAsRoot() {
        let fixture = makeFixture()
        #expect(fixture.navigation.viewControllers.count == 1)
        #expect(fixture.navigation.topViewController is QuizViewController)
    }

    @Test func finishingActionsNotifyDelegateImmediately() {
        let fixture = makeFixture()
        let result = makeResult(fixture, incorrect: [])
        let data = QuizData(words: fixture.words, allWord: fixture.words)

        fixture.coordinator.completeQuizDidSelectAction(.finish, originalQuizData: data, result: result)
        #expect(fixture.delegate.finished == 1)
        fixture.coordinator.completeQuizDidSelectAction(.dismiss, originalQuizData: data, result: result)
        #expect(fixture.delegate.finished == 2)
        fixture.coordinator.quizDidAbortAfterSaveFailure()
        #expect(fixture.delegate.finished == 3)
    }

    @Test func completionPresentsResultScreenFullScreen() async {
        let fixture = makeFixture()
        let data = QuizData(words: fixture.words, allWord: fixture.words)

        fixture.coordinator.quizDidComplete(originalData: data, result: makeResult(fixture, incorrect: [fixture.words[0]]))

        #expect(await waitUntil { fixture.navigation.presentedViewController is CompleteQuizViewController })
        #expect(fixture.navigation.presentedViewController?.modalPresentationStyle == .fullScreen)
        #expect(fixture.delegate.finished == 0)
    }

    @Test func closeAsksForConfirmationInsteadOfFinishing() async throws {
        let fixture = makeFixture()

        fixture.coordinator.quizDidTapClose()

        #expect(await waitUntil { fixture.navigation.presentedViewController is UIAlertController })
        let alert = try #require(fixture.navigation.presentedViewController as? UIAlertController)
        #expect(alert.title == String(localized: "학습 중단"))
        #expect(alert.message == String(localized: "정말로 학습을 중단하시겠습니까?"))
        #expect(alert.actions.map(\.title) == [String(localized: "취소"), String(localized: "확인")])
        #expect(alert.actions.map(\.style) == [.cancel, .destructive])
        #expect(fixture.delegate.finished == 0)
    }

    @Test func retryingIncorrectWordsDismissesResultAndReplacesQuiz() async throws {
        let fixture = makeFixture()
        let first = try #require(fixture.navigation.topViewController)
        let data = QuizData(words: fixture.words, allWord: fixture.words)
        let incorrect = [fixture.words[1]]
        fixture.coordinator.quizDidComplete(originalData: data, result: makeResult(fixture, incorrect: incorrect))
        #expect(await waitUntil { fixture.navigation.presentedViewController is CompleteQuizViewController })

        fixture.coordinator.completeQuizDidSelectAction(.retryIncorrect(words: incorrect), originalQuizData: data,
                                                        result: makeResult(fixture, incorrect: incorrect))

        #expect(await waitUntil {
            fixture.navigation.presentedViewController == nil
                && fixture.navigation.topViewController is QuizViewController
                && fixture.navigation.topViewController !== first
        })
        #expect(fixture.navigation.viewControllers.count == 1)
        #expect(fixture.delegate.finished == 0)
    }
}
