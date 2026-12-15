@testable import Danogotchi
import Testing
import UIKit

@MainActor
final class WindowAppearanceApplierTests {
    @Test func applySetsOverrideOnSceneWindowsAndSystemClearsIt() throws {
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.isHidden = false
        defer { window.isHidden = true }
        let applier = WindowAppearanceApplier()

        applier.apply(.dark)
        #expect(window.overrideUserInterfaceStyle == .dark)

        // 시스템은 오버라이드를 풀어 기기 설정을 따른다
        applier.apply(.system)
        #expect(window.overrideUserInterfaceStyle == .unspecified)
    }

    @Test func windowShownLaterGetsCurrentMode() {
        let applier = WindowAppearanceApplier()
        applier.apply(.dark)
        defer { applier.apply(.system) }
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))

        // 모드를 정한 뒤에 보이는 창(앱의 첫 창)에도 적용된다
        window.isHidden = false
        defer { window.isHidden = true }
        #expect(window.overrideUserInterfaceStyle == .dark)
    }
}
