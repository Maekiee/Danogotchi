import SwiftUI

/// 화면 크기를 읽은 뒤 앱 화면을 조립한다
struct AppRootView: View {
    let appDelegate: AppDelegate

    var body: some View {
        ScreenSizeReader(screenSize: appDelegate.container.screenSize) {
            let main = appDelegate.container.makeMainDIContainer()
            AppView(
                store: appDelegate.store,
                screenAspectRatio: main.makeSettingDIContainer().screenAspectRatio,
                backgroundMaxPixelSize: main.backgroundMaxPixelSize
            )
        }
    }
}
