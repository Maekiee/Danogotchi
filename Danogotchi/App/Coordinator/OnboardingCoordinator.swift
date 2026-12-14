import ComposableArchitecture
import SwiftUI
import UIKit

protocol OnboardingCoordinatorDelegate: AnyObject {
    func onboardingDidComplete()
}

final class OnboardingCoordinator: Coordinator {
    var childCoordinators: [Coordinator] = []
    var navigationController: UINavigationController
    weak var delegate: OnboardingCoordinatorDelegate?
    private let container: OnboardingDIContainer

    init(navigationController: UINavigationController,
         container: OnboardingDIContainer) {
        self.navigationController = navigationController
        self.container = container
    }

    func start() {
        if container.makeOnboardingProgressUseCase().hasSelectedTheme {
            showEggSelection(asRoot: true)
        } else {
            showInterestSelection()
        }
    }

    private func showInterestSelection() {
        let vm = container.makeOnboardingInterestViewModel()
        let vc = OnboardingInterestViewController(viewModel: vm)
        vc.delegate = self
        navigationController.setViewControllers([vc], animated: false)
    }

    private func showSearchTheme() {
        let onDelegate: @MainActor @Sendable (SearchThemeFeature.Action.Delegate) -> Void = { [weak self] event in
            switch event {
            case .themeSaved: self?.didSelectTheme()
            case .myPhotoTapped: self?.didTapMyPhoto()
            }
        }
        let store = Store(initialState: SearchThemeFeature.State(mode: .onboarding)) {
            SearchThemeFeature().forwarding(\.delegate, to: onDelegate)
        }
        navigationController.pushViewController(UIHostingController(rootView: SearchThemeView(store: store)), animated: true)
    }

    /// 알 선택 화면 표시, 재진입으로 첫 화면이면 루트로 설정
    private func showEggSelection(asRoot: Bool = false) {
        let vm = container.makeEggSelectionViewModel()
        let vc = EggSelectionViewController(viewModel: vm)
        vc.delegate = self

        if asRoot {
            navigationController.setViewControllers([vc], animated: false)
        } else {
            navigationController.pushViewController(vc, animated: true)
        }
    }

    private func showPetName(type: PetType) {
        let vm = container.makeOnboardingPetNameViewModel(petType: type)
        let vc = OnboardingPetNameViewController(viewModel: vm)
        vc.delegate = self
        navigationController.pushViewController(vc, animated: true)
    }
}

extension OnboardingCoordinator: OnboardingInterestViewControllerDelegate {
    func onboardingInterestDidFinish() {
        showSearchTheme()
    }
}

extension OnboardingCoordinator {
    private func didSelectTheme() {
        do {
            if try container.makeOnboardingProgressUseCase().isComplete() {
                delegate?.onboardingDidComplete()
            } else {
                showEggSelection()
            }
        } catch {
            container.reportError(error)
            AlertPresenter.showNotificationAlert(
                on: navigationController,
                title: String(localized: "데이터 조회 실패"),
                message: String(localized: "데이터를 불러오지 못했어요. 다시 시도해주세요."),
                confirmTitle: String(localized: "재시도")
            ) { [weak self] in self?.didSelectTheme() }
        }
    }

    func didTapMyPhoto() {
        let onDelegate: @MainActor @Sendable (PhotoThemeFeature.Action.Delegate) -> Void = { [weak self] event in
            switch event {
            case .themeSaved:
                self?.navigationController.dismiss(animated: true) {
                    self?.didSelectTheme()
                }
            case .close:
                self?.navigationController.dismiss(animated: true)
            }
        }
        let store = Store(initialState: PhotoThemeFeature.State(showsCloseButton: true)) {
            PhotoThemeFeature().forwarding(\.delegate, to: onDelegate)
        }
        let vc = UIHostingController(rootView: PhotoThemeView(store: store, targetAspectRatio: container.screenAspectRatio))

        let photoNavigationController = UINavigationController(rootViewController: vc)
        photoNavigationController.modalPresentationStyle = .fullScreen
        navigationController.present(photoNavigationController, animated: true)
    }
}

extension OnboardingCoordinator: EggSelectionViewControllerDelegate {
    func eggSelectionDidFinish(type: PetType) {
        showPetName(type: type)
    }
}

extension OnboardingCoordinator: OnboardingPetNameViewControllerDelegate {
    func onboardingPetNameDidFinish() {
        delegate?.onboardingDidComplete()
    }
}
