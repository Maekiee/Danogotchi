import ComposableArchitecture
import OSLog
import SwiftUI
import UIKit

final class AppFlowCoordinator: Coordinator {
    var childCoordinators: [Coordinator] = []
    var navigationController: UINavigationController
    
    private let window: UIWindow
    private let container: AppDIContainer
    
    init(window: UIWindow, container: AppDIContainer) {
        self.window = window
        navigationController = UINavigationController()
        self.container = container
    }
}

extension AppFlowCoordinator {
    func start() {
        container.makeAppearanceModeUseCase().applySaved()

        do {
            CrashReporter.log("db: prepare_start")
            try container.makeDatabasePreparer().prepareIfNeeded()
            CrashReporter.log("db: prepare_success")
            container.recordStoreContextForCrashReports()

            do {
                try container.makeStudyReminderUseCase().refresh()
            } catch {
                AppLogger.push.error("학습 알림 재예약 실패: \(String(describing: error), privacy: .public)")
                container.reportError(error)
            }

            if try container.makeOnboardingProgressUseCase().isComplete() {
                startMainFlow()
            } else {
                startOnBoardingFlow()
            }
            window.makeKeyAndVisible()
        } catch {
            AppLogger.database.error("앱 시작 데이터 준비 실패: \(String(describing: error), privacy: .public)")
            container.reportError(error)
            let retryViewController = UIViewController()
            retryViewController.view.backgroundColor = UIKitAppColor.background
            window.rootViewController = retryViewController
            window.makeKeyAndVisible()
            DispatchQueue.main.async { [weak self, weak retryViewController] in
                guard let retryViewController else { return }
                AlertPresenter.showNotificationAlert(
                    on: retryViewController,
                    title: String(localized: "데이터 준비 실패"),
                    message: String(localized: "데이터를 준비하지 못했어요. 다시 시도해주세요."),
                    confirmTitle: String(localized: "재시도")
                ) { [weak self] in self?.start() }
            }
        }
    }

    func switchToMainScene() {
        startMainFlow()
        UIView.transition(with: window, duration: 0.3, options: .transitionCrossDissolve) {}
    }
    
    private func startMainFlow() {
        let main = container.makeMainDIContainer()
        let store = Store(initialState: MainFeature.State()) {
            MainFeature()
        }
        window.rootViewController = UIHostingController(rootView: MainView(
            store: store,
            screenAspectRatio: main.makeSettingDIContainer().screenAspectRatio,
            backgroundMaxPixelSize: main.backgroundMaxPixelSize
        ))
    }

    private func startOnBoardingFlow() {
        let onboarding = container.makeOnboardingDIContainer()
        let onDelegate: @MainActor @Sendable (OnboardingFlowFeature.Action.Delegate) -> Void = { [weak self] _ in
            self?.switchToMainScene()
        }
        let hasSelectedTheme = onboarding.makeOnboardingProgressUseCase().hasSelectedTheme
        let store = Store(initialState: OnboardingFlowFeature.State(hasSelectedTheme: hasSelectedTheme)) {
            OnboardingFlowFeature().forwarding(\.delegate, to: onDelegate)
        }
        window.rootViewController = UIHostingController(
            rootView: OnboardingFlowView(store: store, screenAspectRatio: onboarding.screenAspectRatio)
        )
    }
}
