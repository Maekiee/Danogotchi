import ComposableArchitecture
import SwiftUI
import UIKit

final class MainCoordinator: Coordinator {
    var childCoordinators: [Coordinator] = []
    var navigationController: UINavigationController
    private let container: MainDIContainer

    init(
        container: MainDIContainer,
        navigationController: UINavigationController
    ) {
        self.container = container
        self.navigationController = navigationController
    }
    
    func start() {
        let exploreVocabVm = container.makeExploreVocabViewModel()
        let exploreVocabVc = ExploreVocabViewController(
            viewModel: exploreVocabVm,
            backgroundMaxPixelSize: container.backgroundMaxPixelSize
        )
        exploreVocabVc.delegate = self
        navigationController.setViewControllers([exploreVocabVc], animated: false)
    }
}

extension MainCoordinator: ExploreVocabViewControllerDelegate {
    func exploreVocabDidTapLibrary() {
        let nav = UINavigationController()
        nav.modalPresentationStyle = .fullScreen
        let libraryCoordinator = LibraryCoordinator(
            container: container.makeLibraryDIContainer(),
            navigationController: nav
        )
        libraryCoordinator.delegate = self
        addChild(libraryCoordinator)
        libraryCoordinator.start()
        navigationController.present(nav, animated: true)
    }
    
    func exploreVocabDidTapSetting() {
        let nav = UINavigationController()
        nav.modalPresentationStyle = .fullScreen
        let settingCoordinator = SettingCoordinator(
            container: container.makeSettingDIContainer(),
            navigationController: nav
        )
        settingCoordinator.delegate = self
        addChild(settingCoordinator)
        settingCoordinator.start()
        navigationController.present(nav, animated: true)
    }
    
    /// 학습 통계
    func didTapCalendarButton() {
        let nav = UINavigationController()
        let onDelegate: @MainActor @Sendable (CalendarFeature.Action.Delegate) -> Void = { [weak self, weak nav] event in
            guard let nav else { return }
            switch event {
            case .close: nav.presentingViewController?.dismiss(animated: true)
            case let .navigate(destination): self?.showStudyStats(destination, in: nav)
            }
        }
        let store = Store(initialState: CalendarFeature.State()) {
            CalendarFeature()
            Reduce { _, action in
                guard case let .delegate(event) = action else { return .none }
                return .run { _ in await onDelegate(event) }
            }
        }
        let vc = UIHostingController(rootView: CalendarView(store: store))
        
        nav.setViewControllers([vc], animated: false)
        nav.modalPresentationStyle = .fullScreen
        navigationController.present(nav, animated: true)
    }

    private func showStudyStats(_ destination: StudyStatsDestination, in nav: UINavigationController) {
        guard nav.transitionCoordinator == nil, nav.presentedViewController == nil else { return }
        switch destination {
        case .stats:
            let onDelegate: @MainActor @Sendable (StudyStatsFeature.Action.Delegate) -> Void = { [weak self, weak nav] event in
                guard let nav else { return }
                switch event {
                case .close: nav.presentingViewController?.dismiss(animated: true)
                case let .navigate(destination): self?.showStudyStats(destination, in: nav)
                }
            }
            let store = Store(initialState: StudyStatsFeature.State()) {
                StudyStatsFeature()
                Reduce { _, action in
                    guard case let .delegate(event) = action else { return .none }
                    return .run { _ in await onDelegate(event) }
                }
            }
            nav.pushViewController(UIHostingController(rootView: StudyStatsView(store: store)), animated: true)
        case let .words(words):
            let view = StudyStatsWordListView(
                words: words,
                onSelect: { [weak self, weak nav] word in
                    guard let nav else { return }
                    self?.showStudyStats(.word(word, isDaily: false), in: nav)
                },
                onClose: { [weak nav] in nav?.presentingViewController?.dismiss(animated: true) }
            )
            nav.pushViewController(UIHostingController(rootView: view), animated: true)
        case let .word(word, isDaily):
            let controller: UIViewController = isDaily
                ? UIHostingController(rootView: CalendarWordDetailView(word: word))
                : UIHostingController(rootView: StudyStatsWordDetailView(word: word))
            controller.modalPresentationStyle = .pageSheet
            controller.sheetPresentationController?.detents = [.medium(), .large()]
            controller.sheetPresentationController?.prefersGrabberVisible = true
            nav.present(controller, animated: true)
        }
    }

    /// 학습하기
    func exploreVocabDidTapStartQuiz(quizData: QuizData) {
        let nav = UINavigationController()
        nav.setNavigationBarHidden(true, animated: false)
        nav.modalPresentationStyle = .fullScreen
        let quizCoordinator = QuizCoordinator(
            container: container.makeQuizDIContainer(),
            navigationController: nav,
            quizData: quizData
        )
        quizCoordinator.delegate = self
        addChild(quizCoordinator)
        quizCoordinator.start()
        navigationController.present(nav, animated: true)
    }
    
    /// 펫 탭
    func didTapPet() {
        let vm = container.makePetViewModel()
        let vc = PetViewController(viewModel: vm)
        vc.delegate = self
        let nav = UINavigationController(rootViewController: vc)
        nav.modalPresentationStyle = .fullScreen
        navigationController.present(nav, animated: true)
    }
}

extension MainCoordinator: PetViewControllerDelegate {
    func petDidTapClose() {
        navigationController.dismiss(animated: true)
    }
}

extension MainCoordinator: LibraryCoordinatorDelegate {
    func libraryCoordinatorDidFinish() {
        childCoordinators.removeAll { $0 is LibraryCoordinator }
    }
}

extension MainCoordinator: SettingCoordinatorDelegate {
    func settingCoordinatorDidFinish() {
        childCoordinators.removeAll { $0 is SettingCoordinator }
    }
}

extension MainCoordinator: QuizCoordinatorDelegate {
    func quizCoordinatorDidFinish() {
        childCoordinators.removeAll { $0 is QuizCoordinator }
    }
}
