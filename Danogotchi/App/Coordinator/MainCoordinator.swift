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
        let onDelegate: @MainActor @Sendable (LibraryFlowFeature.Action.Delegate) -> Void = { [weak self] _ in
            self?.navigationController.dismiss(animated: true)
        }
        let store = Store(initialState: LibraryFlowFeature.State()) {
            LibraryFlowFeature().forwarding(\.delegate, to: onDelegate)
        }
        let vc = UIHostingController(rootView: LibraryFlowView(store: store))
        vc.modalPresentationStyle = .fullScreen
        navigationController.present(vc, animated: true)
    }

    func exploreVocabDidTapSetting() {
        let onDelegate: @MainActor @Sendable (SettingFlowFeature.Action.Delegate) -> Void = { [weak self] _ in
            self?.navigationController.dismiss(animated: true)
        }
        let store = Store(initialState: SettingFlowFeature.State()) {
            SettingFlowFeature().forwarding(\.delegate, to: onDelegate)
        }
        let view = SettingFlowView(store: store, screenAspectRatio: container.makeSettingDIContainer().screenAspectRatio)
        let vc = UIHostingController(rootView: view)
        vc.modalPresentationStyle = .fullScreen
        navigationController.present(vc, animated: true)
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
            CalendarFeature().forwarding(\.delegate, to: onDelegate)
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
                StudyStatsFeature().forwarding(\.delegate, to: onDelegate)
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
        let onDelegate: @MainActor @Sendable (QuizFlowFeature.Action.Delegate) -> Void = { [weak self] _ in
            self?.navigationController.dismiss(animated: true)
        }
        let store = Store(initialState: QuizFlowFeature.State(quizData: quizData)) {
            QuizFlowFeature().forwarding(\.delegate, to: onDelegate)
        }
        let vc = UIHostingController(rootView: QuizFlowView(store: store))
        vc.modalPresentationStyle = .fullScreen
        navigationController.present(vc, animated: true)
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
