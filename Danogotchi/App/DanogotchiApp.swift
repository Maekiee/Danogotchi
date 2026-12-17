import ComposableArchitecture
import SwiftUI

@main
struct DanogotchiApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        WindowGroup {
            Group {
                #if DEBUG
                    if let store = UITestingSupport.studyStatsStore {
                        StudyStatsFlowView(store: store)
                    } else {
                        rootView
                    }
                #else
                    rootView
                #endif
            }
            .modifier(SceneLifecycleLogger())
        }
    }

    private var rootView: some View {
        ScreenSizeReader(screenSize: appDelegate.container.screenSize) { appView }
    }

    private var appView: some View {
        let main = appDelegate.container.makeMainDIContainer()
        return AppView(
            store: appDelegate.store,
            screenAspectRatio: main.makeSettingDIContainer().screenAspectRatio,
            backgroundMaxPixelSize: main.backgroundMaxPixelSize
        )
    }
}
