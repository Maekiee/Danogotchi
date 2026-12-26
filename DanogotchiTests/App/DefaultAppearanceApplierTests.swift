@testable import Danogotchi
@testable import Domain
import Testing
import UIKit

@MainActor
final class DefaultAppearanceApplierTests {
    @Test func applySetsOverrideOnSceneWindowsAndSystemClearsIt() throws {
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.isHidden = false
        defer { window.isHidden = true }
        let applier = DefaultAppearanceApplier()

        applier.apply(.dark)
        #expect(window.overrideUserInterfaceStyle == .dark)

        applier.apply(.system)
        #expect(window.overrideUserInterfaceStyle == .unspecified)
    }

    @Test func windowShownLaterGetsCurrentMode() {
        let applier = DefaultAppearanceApplier()
        applier.apply(.dark)
        defer { applier.apply(.system) }
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))

        window.isHidden = false
        defer { window.isHidden = true }
        #expect(window.overrideUserInterfaceStyle == .dark)
    }
}
