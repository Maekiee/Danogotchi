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
        let onDelegate: @MainActor @Sendable (StudyStatsFlowFeature.Action.Delegate) -> Void = { [weak self] _ in
            self?.navigationController.dismiss(animated: true)
        }
        let store = Store(initialState: StudyStatsFlowFeature.State()) {
            StudyStatsFlowFeature().forwarding(\.delegate, to: onDelegate)
        }
        let vc = UIHostingController(rootView: StudyStatsFlowView(store: store))
        vc.modalPresentationStyle = .fullScreen
        navigationController.present(vc, animated: true)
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
        let onDelegate: @MainActor @Sendable (PetFeature.Action.Delegate) -> Void = { [weak self] _ in
            self?.navigationController.dismiss(animated: true)
        }
        let store = Store(initialState: PetFeature.State()) {
            PetFeature().forwarding(\.delegate, to: onDelegate)
        }
        let vc = UIHostingController(rootView: PetView(store: store))
        vc.modalPresentationStyle = .fullScreen
        navigationController.present(vc, animated: true)
    }
}
