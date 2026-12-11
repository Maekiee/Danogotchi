@testable import Danogotchi
import Foundation
import SwiftUI
import Testing
import UIKit

@MainActor
final class PhotoThemeCoordinatorTests {
    @Test func settingMyPhotoPushesPhotoThemeScreen() {
        let navigationController = UINavigationController(rootViewController: UIViewController())
        let coordinator = SettingCoordinator(
            container: AppDIContainer(screenPixelSize: CGSize(width: 1179, height: 2556), window: UIWindow())
                .makeMainDIContainer().makeSettingDIContainer(),
            navigationController: navigationController
        )

        coordinator.didTapMyPhoto()

        #expect(navigationController.topViewController is UIHostingController<PhotoThemeView>)
    }
}
