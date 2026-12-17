@testable import Danogotchi
import Foundation
import Testing

/// Composition Root가 모든 기능 컨테이너와 화면 의존성을 조립할 수 있는지 — 배선 누락은 런타임 크래시로만 드러난다
@MainActor
final class AppDIContainerTests {
    @Test func everyFeatureContainerBuildsItsScreens() {
        let app = AppDIContainer()

        _ = app.makeAppearanceModeUseCase()
        _ = app.makeMainDIContainer()
    }

    @Test func screenSizeSetAfterBuildingIsRead() {
        let app = AppDIContainer()
        let main = app.makeMainDIContainer()
        let size = CGSize(width: 1179, height: 2556)

        app.screenSize.pixels = size

        #expect(main.backgroundMaxPixelSize == 2556)
        #expect(main.makeSettingDIContainer().screenAspectRatio == size.width / size.height)
    }
}
